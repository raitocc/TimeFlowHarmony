import { BusinessError } from '@kit.BasicServicesKit';
import { BaseRecord, BillModel, DiaryModel, TodoModel } from '../model/Schema';
import { DBManager } from './DBManager';
import { HttpUtil } from './HttpUtil';
import { UserStore } from './UserStore';


// DTO 定义
interface SyncPayload {
  diaries?: DiaryModel[];
  bills?: BillModel[];
  todos?: TodoModel[];
  // 📝 修正：后端开启了 SnakeCase，所以这里必须用下划线，否则后端收不到时间
  last_sync_time?: number;
}

interface PushResult {
  success_diary_ids: string[];
  success_bill_ids: string[];
  success_todo_ids: string[];
}

interface PullResult {
  diaries: DiaryModel[];
  bills: BillModel[];
  todos: TodoModel[];
}

interface RemoteDTO extends BaseRecord {
  createTime?: number;
  updateTime?: number;
  isDeleted?: number;
  userId?: string;
}

export class SyncService {

  /**
   * 执行全量同步 (Push + Pull)
   */
  static async syncFull(context?: UIContext): Promise<boolean> {
    const token = await UserStore.getToken();
    if (!token) {
      context?.getPromptAction().showToast({ message: '请先登录以同步数据' });
      return false;
    }

    if (context) context.getPromptAction().showToast({ message: '正在同步...' });

    // 🕒 1. 获取本地记录的上次同步时间
    const lastTime = await UserStore.getLastSyncTime();
    // 🕒 2. 记录本次同步开始的时间点 (作为下一次的基准)
    // 技巧：为了防止漏掉同步过程中产生的数据，这里取当前时间，甚至可以稍微回退一点点(比如减去1秒)
    const thisSyncTime = Date.now();

    try {
      // === Phase 1: Push (上传) ===
      const dirtyDiaries = await DBManager.queryDirty<DiaryModel>('local_diary');
      const dirtyBills = await DBManager.queryDirty<BillModel>('local_bill');
      const dirtyTodos = await DBManager.queryDirty<TodoModel>('local_todo');

      console.info(`[Sync] Found dirty data: Diary=${dirtyDiaries.length}, Bill=${dirtyBills.length}, Todo=${dirtyTodos.length}`);

      if (dirtyDiaries.length > 0 || dirtyBills.length > 0 || dirtyTodos.length > 0) {
        console.info('[Sync] Start Push...');
        const pushPayload: SyncPayload = {
          diaries: dirtyDiaries,
          bills: dirtyBills,
          todos: dirtyTodos
        };

        const pushRes = await HttpUtil.post<PushResult>('/sync/push', pushPayload);

        console.info(`[Sync] Push response: DiaryIDs=${pushRes.success_diary_ids?.length}, BillIDs=${pushRes.success_bill_ids?.length}`);

        await SyncService.markAsClean('local_diary', pushRes.success_diary_ids);
        await SyncService.markAsClean('local_bill', pushRes.success_bill_ids);
        await SyncService.markAsClean('local_todo', pushRes.success_todo_ids);
        console.info('[Sync] Mark clean finished');
      } else {
        console.info('[Sync] No dirty data to push');
      }

      // === Phase 2: Pull (拉取) ===
      console.info(`[Sync] Start Pull (lastTime=${lastTime})...`);

      // 📝 修正：构造请求体时，使用下划线 key 'last_sync_time'
      const pullPayload: SyncPayload = { last_sync_time: lastTime };
      const pullRes = await HttpUtil.post<PullResult>('/sync/pull', pullPayload);

      let pullCount = 0;
      if (pullRes.diaries) pullCount += pullRes.diaries.length;
      if (pullRes.bills) pullCount += pullRes.bills.length;
      if (pullRes.todos) pullCount += pullRes.todos.length;

      console.info(`[Sync] Pull response total items: ${pullCount}`);

      // === Phase 3: Merge (合并) ===
      if (pullRes.diaries && pullRes.diaries.length > 0) {
        for (const d of pullRes.diaries) await SyncService.saveRemoteData('local_diary', d);
      }
      if (pullRes.bills && pullRes.bills.length > 0) {
        for (const b of pullRes.bills) await SyncService.saveRemoteData('local_bill', b);
      }
      if (pullRes.todos && pullRes.todos.length > 0) {
        for (const t of pullRes.todos) await SyncService.saveRemoteData('local_todo', t);
      }

      // 🕒 4. 同步全部成功后，更新本地的“上次同步时间”
      // 只有 Push 和 Pull 都没报错，才更新这个时间
      await UserStore.setLastSyncTime(thisSyncTime);

      if (context) context.getPromptAction().showToast({ message: '同步完成 ✅' });
      return true;

    } catch (err) {
      const error = err as BusinessError;
      console.error(`[Sync] Failed: ${error.message}`);
      if (context) context.getPromptAction().showToast({ message: '同步失败，请重试' });
      return false;
    }
  }

  // 兼容旧方法名
  static async syncPush(context?: UIContext): Promise<boolean> {
    return SyncService.syncFull(context);
  }

  // 辅助：将本地数据标记为已同步
  private static async markAsClean(tableName: string, ids: string[]) {
    if (!ids || ids.length === 0) return;
    // 简单优化：如果ID很多，循环update可能略慢，但几百条以内没问题
    for (const id of ids) {
      const sql = `UPDATE ${tableName} SET is_dirty = 0 WHERE id = ?`;
      try {
        await DBManager.executeSql(sql, [id]);
      } catch (e) {
        console.error(`[Sync] Mark clean error for ${id}: ${JSON.stringify(e)}`);
      }
    }
  }

  // 辅助：保存云端下来的数据
  private static async saveRemoteData(tableName: string, record: BaseRecord) {
    const raw = record as RemoteDTO;

    if (raw.createTime !== undefined && (raw.create_time === undefined || raw.create_time === 0)) {
      raw.create_time = raw.createTime;
    }
    if (raw.updateTime !== undefined && (raw.update_time === undefined || raw.update_time === 0)) {
      raw.update_time = raw.updateTime;
    }
    if (raw.isDeleted !== undefined && (raw.is_deleted === undefined)) {
      raw.is_deleted = raw.isDeleted;
    }
    if (raw.userId !== undefined && (raw.user_id === undefined || raw.user_id === '')) {
      raw.user_id = raw.userId;
    }

    raw.is_dirty = 0;

    await DBManager.insertSyncedData(tableName, raw);
  }
}