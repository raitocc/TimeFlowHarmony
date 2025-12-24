import relationalStore from '@ohos.data.relationalStore';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS'; // 用于生成 UUID
import { BaseRecord } from '../model/Schema';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'timeflow.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

export class DBManager {
  private static store: relationalStore.RdbStore | null = null;

  static async init(context: common.UIAbilityContext): Promise<void> {
    try {
      DBManager.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      console.info('[DBManager] RdbStore initialized');

      // 建表逻辑 (同上，省略重复部分，保持原样即可)
      // ... (CREATE TABLE 语句) ...

      // 这里为了演示完整性，把建表语句再写一遍，确保你复制过去能跑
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
        create_time INTEGER,
        update_time INTEGER,
        is_dirty INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )`;

      if (DBManager.store) {
        await DBManager.store.executeSql(sqlDiary);
        await DBManager.store.executeSql(sqlBill);
        await DBManager.store.executeSql(sqlTodo);
      }
    } catch (err) {
      console.error(`[DBManager] Init failed: ${(err as BusinessError).message}`);
    }
  }

  // ================= 增 / 改 (Upsert) =================

  /**
   * 插入或更新记录
   * @param tableName 表名 ('local_diary', 'local_bill'...)
   * @param record 数据对象
   */
  static async insertOrUpdate(tableName: string, record: BaseRecord): Promise<boolean> {
    if (!DBManager.store) return false;

    // 1. 准备 ValuesBucket
    const valueBucket: relationalStore.ValuesBucket = {
      'id': record.id,
      'user_id': record.user_id,
      'create_time': record.create_time,
      'update_time': record.update_time,
      'is_dirty': record.is_dirty,
      'is_deleted': record.is_deleted
    };

    // 自动补充 UUID (如果没传)
    if (!record.id) {
      record.id = util.generateRandomUUID(true);
      valueBucket['id'] = record.id;
    }

    // 强制标记为脏数据 (需要同步)
    valueBucket['is_dirty'] = 1;
    valueBucket['update_time'] = Date.now();

    try {
      // 尝试插入，如果主键冲突则替换 (Replace) - 这就是 Upsert
      // 注意：RdbStore 没有直接的 upsert，通常用 insert (冲突策略 REPLACE)
      await DBManager.store.insert(tableName, valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
      return true;
    } catch (err) {
      console.error(`[DBManager] Upsert failed: ${(err as BusinessError).message}`);
      return false;
    }
  }

  // ================= 删 (Logical Delete) =================

  /**
   * 逻辑删除
   * @param tableName 表名
   * @param id 主键
   */
  static async deleteLogical(tableName: string, id: string): Promise<boolean> {
    if (!DBManager.store) return false;

    const valueBucket: relationalStore.ValuesBucket = {
      'is_deleted': 1,
      'is_dirty': 1, // 删除操作也需要同步给云端
      'update_time': Date.now()
    };

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('id', id);

    try {
      await DBManager.store.update(valueBucket, predicates);
      return true;
    } catch (err) {
      console.error(`[DBManager] Delete failed: ${(err as BusinessError).message}`);
      return false;
    }
  }

  // ================= 查 (Query) =================

  static async queryAll<T>(tableName: string): Promise<T[]> {
    if (!DBManager.store) return [];

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('is_deleted', 0); // 只查未删除的
    predicates.orderByDesc('create_time'); // 按时间倒序

    try {
      let resultSet = await DBManager.store.query(predicates);
      let result: T[] = [];
      while (resultSet.goToNextRow()) {
        result.push(DBManager.parseRow(resultSet) as T);
      }
      resultSet.close();
      return result;
    } catch (err) {
      console.error(`[DBManager] Query failed: ${(err as BusinessError).message}`);
      return [];
    }
  }

  /**
   * 获取需同步的脏数据
   */
  static async queryDirty<T>(tableName: string): Promise<T[]> {
    if (!DBManager.store) return [];
    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('is_dirty', 1);
    let resultSet = await DBManager.store.query(predicates);
    // ... 转换逻辑同上 ...
    let result: T[] = [];
    while (resultSet.goToNextRow()) {
      result.push(DBManager.parseRow(resultSet) as T);
    }
    resultSet.close();
    return result;
  }

  // ================= 内部工具 =================

  private static parseRow(resultSet: relationalStore.ResultSet): Record<string, Object | null> {
    let row: Record<string, Object | null> = {};
    const columnNames = resultSet.columnNames;

    columnNames.forEach(col => {
      let index = resultSet.getColumnIndex(col);

      // 根据字段类型智能解析
      // ⚠️ 注意：SQLite 返回的没有 boolean，只有 0/1，前端展示时可能需要转换
      if (['amount'].includes(col)) {
        row[col] = resultSet.getDouble(index);
      } else if (['create_time', 'update_time', 'is_dirty', 'is_deleted', 'is_completed', 'deadline'].includes(col)) {
        row[col] = resultSet.getLong(index);
      } else {
        // 默认为 String
        row[col] = resultSet.getString(index);
      }
    });
    return row;
  }
}