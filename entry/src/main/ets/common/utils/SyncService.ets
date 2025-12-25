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
  lastSyncTime?: number;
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

// ✅ 解决方案：定义一个本地接口，扩展 BaseRecord 以包含可能存在的驼峰字段
// 这样我们在处理 backend 数据时就不用 as any 了
interface RemoteDTO extends BaseRecord {
  createTime?: number;
  updateTime?: number;
  isDeleted?: number;
  userId?: string;
}

export class SyncService {
  /**
   * 执行全量同步 (Push + Pull)
   * 流程：先推本地脏数据 -> 再拉云端新数据 -> 合并
   */
  static async syncFull(context?: UIContext): Promise<boolean> {
    const token = await UserStore.getToken();
    if (!token) {
      context?.getPromptAction().showToast({ message: '请先登录以同步数据' });
      return false;
    }

    if (context) {
      context.getPromptAction().showToast({ message: '正在同步...' });
    }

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

        // 调用 Push 接口
        const pushRes = await HttpUtil.post<PushResult>('/sync/push', pushPayload);

        console.info(`[Sync] Push response: DiaryIDs=${pushRes.success_diary_ids?.length}, BillIDs=${pushRes.success_bill_ids?.length}`);

        // 标记本地为 clean (已同步)
        await SyncService.markAsClean('local_diary', pushRes.success_diary_ids);
        await SyncService.markAsClean('local_bill', pushRes.success_bill_ids);
        await SyncService.markAsClean('local_todo', pushRes.success_todo_ids);
        console.info('[Sync] Mark clean finished');
      } else {
        console.info('[Sync] No dirty data to push');
      }

      // === Phase 2: Pull (拉取) ===
      console.info('[Sync] Start Pull...');
      // 暂时全量拉取
      const lastTime = 0;

      const pullPayload: SyncPayload = { lastSyncTime: lastTime };
      const pullRes = await HttpUtil.post<PullResult>('/sync/pull', pullPayload);

      console.info(`[Sync] Pull response: Diaries=${pullRes.diaries?.length}`);

      // === Phase 3: Merge (合并) ===
      if (pullRes.diaries && pullRes.diaries.length > 0) {
        for (const d of pullRes.diaries) {
          await SyncService.saveRemoteData('local_diary', d);
        }
      }
      if (pullRes.bills && pullRes.bills.length > 0) {
        for (const b of pullRes.bills) {
          await SyncService.saveRemoteData('local_bill', b);
        }
      }
      if (pullRes.todos && pullRes.todos.length > 0) {
        for (const t of pullRes.todos) {
          await SyncService.saveRemoteData('local_todo', t);
        }
      }

      if (context) {
        context.getPromptAction().showToast({ message: '同步完成 ✅' });
      }
      return true;

    } catch (err) {
      const error = err as BusinessError;
      console.error(`[Sync] Failed: ${error.message}`);
      if (context) {
        context.getPromptAction().showToast({ message: '同步失败，请重试' });
      }
      return false;
    }
  }

  // 兼容旧方法名
  static async syncPush(context?: UIContext): Promise<boolean> {
    return SyncService.syncFull(context);
  }

  // 辅助：将本地数据标记为已同步 (is_dirty = 0)
  private static async markAsClean(tableName: string, ids: string[]) {
    if (!ids || ids.length === 0) {
      console.warn(`[Sync] No IDs returned for ${tableName} to mark as clean.`);
      return;
    }
    console.info(`[SyncDebug] trying to clean table ${tableName} with IDs: ${JSON.stringify(ids)}`);
    let successCount = 0;
    for (const id of ids) {
      const sql = `UPDATE ${tableName} SET is_dirty = 0 WHERE id = ?`;
      try {
        await DBManager.executeSql(sql, [id]);
        successCount++;
      } catch (e) {
        console.error(`[Sync] Mark clean error for ${id}: ${JSON.stringify(e)}`);
      }
    }
    console.info(`[Sync] Marked ${successCount}/${ids.length} records as clean in ${tableName}`);
  }

  // 辅助：保存云端下来的数据
  private static async saveRemoteData(tableName: string, record: BaseRecord) {
    // 🔥 核心修改：使用类型断言 (as RemoteDTO) 替代 any
    // 这样既符合 ArkTS 规范，又能安全访问可能存在的驼峰字段
    const raw = record as RemoteDTO;

    // 手动映射字段检查：如果存在 createTime (驼峰) 且 create_time (下划线) 未定义或为空，则赋值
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