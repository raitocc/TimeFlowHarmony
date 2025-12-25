import relationalStore from '@ohos.data.relationalStore';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { BaseRecord, DiaryModel, BillModel, TodoModel } from '../model/Schema';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'timeflow.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

export class DBManager {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.Context): Promise<void> {
    try {
      DBManager.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      console.info('[DBManager] RdbStore initialized');

      const sqlDiary = `CREATE TABLE IF NOT EXISTS local_diary (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        content TEXT,
        mood TEXT,
        weather TEXT,
        images TEXT,
        create_time INTEGER,
        update_time INTEGER,
        is_dirty INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )`;
      const sqlBill = `CREATE TABLE IF NOT EXISTS local_bill (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        amount REAL,
        type TEXT,
        remark TEXT,
        create_time INTEGER,
        update_time INTEGER,
        is_dirty INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )`;
      const sqlTodo = `CREATE TABLE IF NOT EXISTS local_todo (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        content TEXT,
        is_completed INTEGER DEFAULT 0,
        deadline INTEGER,
        reminder_id INTEGER,
        create_time INTEGER,
        update_time INTEGER,
        is_dirty INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )`;

      if (DBManager.store) {
        await DBManager.store.executeSql(sqlDiary);
        await DBManager.store.executeSql(sqlBill);
        await DBManager.store.executeSql(sqlTodo);

        try {
          await DBManager.store.executeSql('ALTER TABLE local_todo ADD COLUMN reminder_id INTEGER');
          console.info('[DBManager] Migrated: added reminder_id column');
        } catch (e) {
          // 忽略 "Duplicate column name" 错误
        }

        await DBManager.checkAndSeedData();
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Init failed: ${error.message}`);
    }
  }

  // ================= 增 / 改 (Upsert) - 用户本地操作 =================

  static async insertOrUpdate(tableName: string, record: BaseRecord): Promise<boolean> {
    if (!DBManager.store) {
      return false;
    }

    if (!record.id) {
      record.id = util.generateRandomUUID(true);
    }

    // 🚨 注意：这里是用户操作，所以强制更新时间和脏标记
    record.update_time = Date.now();
    record.is_dirty = 1;

    const jsonStr = JSON.stringify(record);
    const recordMap = JSON.parse(jsonStr) as Record<string, Object>;

    const valueBucket: relationalStore.ValuesBucket = {};
    const keys = Object.keys(recordMap);

    for (const key of keys) {
      const val = recordMap[key];
      if (val !== undefined && val !== null) {
        valueBucket[key] = val as relationalStore.ValueType;
      }
    }

    try {
      await DBManager.store.insert(tableName, valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
      return true;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Upsert failed: ${error.message}`);
      return false;
    }
  }

  // ================= 🔥 新增：通用更新方法 (Update) =================
  // 专门用于部分字段更新 (如 tod0 打钩)，Index.ets 中调用
  static async update(valueBucket: relationalStore.ValuesBucket,
    predicates: relationalStore.RdbPredicates): Promise<number> {
    if (!DBManager.store) {
      return 0;
    }

    try {
      const rows = await DBManager.store.update(valueBucket, predicates);
      return rows; // 返回受影响的行数
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Update failed: ${error.message}`);
      return 0;
    }
  }

  // ================= 🔥 新增：同步专用保存 (Insert Synced Data) =================
  // 核心区别：完全信任 record 里的 update_time 和 is_dirty，不强制覆盖
  static async insertSyncedData(tableName: string, record: BaseRecord): Promise<boolean> {
    if (!DBManager.store) {
      return false;
    }
    if (!record.id) {
      return false;
    } // 同步数据必须有 ID

    // 1. 拷贝数据 (防止修改原对象引用)
    const jsonStr = JSON.stringify(record);
    const recordMap = JSON.parse(jsonStr) as Record<string, Object>;

    // 2. 强制修正状态 (虽然 SyncService 设置了 0，但这里作为最后一道防线确保为 0)
    recordMap['is_dirty'] = 0;
    // ⚠️ 关键：绝对不要覆盖 update_time，保留云端的数值！

    const valueBucket: relationalStore.ValuesBucket = {};
    const keys = Object.keys(recordMap);

    for (const key of keys) {
      const val = recordMap[key];
      if (val !== undefined && val !== null) {
        valueBucket[key] = val as relationalStore.ValueType;
      }
    }

    try {
      // 使用 REPLACE 策略覆盖本地旧数据
      await DBManager.store.insert(tableName, valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
      return true;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] InsertSyncedData failed: ${error.message}`);
      return false;
    }
  }

  // ================= 删 (Logical Delete) =================

  static async deleteLogical(tableName: string, id: string): Promise<boolean> {
    if (!DBManager.store) {
      return false;
    }

    const valueBucket: relationalStore.ValuesBucket = {
      'is_deleted': 1,
      'is_dirty': 1,
      'update_time': Date.now()
    };

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('id', id);

    try {
      await DBManager.store.update(valueBucket, predicates);
      return true;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Delete failed: ${error.message}`);
      return false;
    }
  }

  // ================= 查 (Query) =================

  static async queryAll<T>(tableName: string): Promise<T[]> {
    if (!DBManager.store) {
      return [];
    }

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('is_deleted', 0);
    predicates.orderByDesc('create_time');

    try {
      let resultSet = await DBManager.store.query(predicates);
      let result: T[] = [];
      while (resultSet.goToNextRow()) {
        result.push(DBManager.parseRow(resultSet) as T);
      }
      resultSet.close();
      return result;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Query failed: ${error.message}`);
      return [];
    }
  }


  // ==== 根据 ID 查询单条记录 (用于详情页刷新) ====
  static async queryById<T>(tableName: string, id: string): Promise<T | null> {
    if (!DBManager.store) {
      return null;
    }

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('id', id);
    predicates.equalTo('is_deleted', 0);

    try {
      let resultSet = await DBManager.store.query(predicates);
      if (resultSet.rowCount > 0 && resultSet.goToFirstRow()) {
        const item = DBManager.parseRow(resultSet) as T;
        resultSet.close();
        return item;
      }
      resultSet.close();
      return null;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] QueryById failed: ${error.message}`);
      return null;
    }
  }

  // 查询所有脏数据 (需同步的数据)
  static async queryDirty<T>(tableName: string): Promise<T[]> {
    if (!DBManager.store) {
      return [];
    }

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('is_dirty', 1); // 查脏位

    try {
      let resultSet = await DBManager.store.query(predicates);
      let result: T[] = [];
      while (resultSet.goToNextRow()) {
        result.push(DBManager.parseRow(resultSet) as T);
      }
      resultSet.close();
      return result;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] QueryDirty failed: ${error.message}`);
      return [];
    }
  }

  // 执行原生 SQL (用于批量更新状态)
  static async executeSql(sql: string, args: Array<relationalStore.ValueType> = []): Promise<void> {
    if (!DBManager.store) {
      return;
    }
    try {
      await DBManager.store.executeSql(sql, args);
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] ExecuteSql failed: ${error.message}`);
    }
  }

  // ================= 内部工具 =================

  private static parseRow(resultSet: relationalStore.ResultSet): Record<string, relationalStore.ValueType> {
    let row: Record<string, relationalStore.ValueType> = {};
    const columnNames = resultSet.columnNames;

    for (const col of columnNames) {
      let index = resultSet.getColumnIndex(col);

      if (['amount'].includes(col)) {
        row[col] = resultSet.getDouble(index);
      } else if (['create_time', 'update_time', 'is_dirty', 'is_deleted', 'is_completed', 'deadline'].includes(col)) {
        row[col] = resultSet.getLong(index);
      } else {
        row[col] = resultSet.getString(index);
      }
    }
    return row;
  }

  // ================= 种子数据 (Seed) =================
  // 构建欢迎内容（私有方法）


  private static async checkAndSeedData() {
    if (!DBManager.store) {
      return;
    }

    // 1) 检查 local_diary 是否已有数据（有就不再 seed）
    const predicates = new relationalStore.RdbPredicates('local_diary');
    const resultSet = await DBManager.store.query(predicates);
    const hasData = resultSet.rowCount > 0;
    resultSet.close();
    if (hasData) {
      return;
    }

    console.info('[DBManager] Seeding sample data...');
    const now = Date.now();

    // 2) 生成 1 条欢迎日记
    const diaries: DiaryModel[] = [
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: buildWelcomeContent(),
        mood: 'excited',
        weather: 'sunny',
        create_time: now,
        update_time: now,
        is_dirty: 1,
        is_deleted: 0
      },
    ];
    for (const d of diaries) {
      await DBManager.insertOrUpdate('local_diary', d);
    }
    console.info('[DBManager] Seed data inserted!');
  }
}

function buildWelcomeContent(): string {
  return `
欢迎来到流年笔记！✨
点击底部➕记录生活点滴`;
}
