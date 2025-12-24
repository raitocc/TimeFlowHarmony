import relationalStore from '@ohos.data.relationalStore';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'timeflow.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

export class DBManager {
  private static store: relationalStore.RdbStore | null = null;

  /**
   * 初始化数据库 (建表)
   */
  static async init(context: common.UIAbilityContext): Promise<void> {
    try {
      DBManager.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      console.info('[DBManager] RdbStore initialized');

      // 建表 SQL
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
        console.info('[DBManager] Tables created');
      }
    } catch (err) {
      console.error(`[DBManager] Init failed: ${(err as BusinessError).message}`);
    }
  }

  /**
   * 通用查询方法
   * @param tableName 表名
   * @returns 结果数组
   */
  static async queryAll<T>(tableName: string): Promise<T[]> {
    if (!DBManager.store) return [];

    // 谓词：查询未删除的数据，按时间倒序
    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('is_deleted', 0);
    predicates.orderByDesc('create_time');

    try {
      let resultSet = await DBManager.store.query(predicates);
      let result: T[] = [];

      // 遍历结果集
      while (resultSet.goToNextRow()) {
        const row = DBManager.parseRow(resultSet);
        result.push(row as T);
      }
      resultSet.close();
      return result;
    } catch (err) {
      console.error(`[DBManager] Query failed: ${(err as BusinessError).message}`);
      return [];
    }
  }

  /**
   * 解析单行数据 (简易版映射，具体需根据字段类型调整)
   */
  private static parseRow(resultSet: relationalStore.ResultSet): Record<string, Object | null> {
    let row: Record<string, Object | null> = {};
    const columnNames = resultSet.columnNames;

    columnNames.forEach(col => {
      // 根据列名或尝试获取类型，这里简化处理，假设大概知道类型
      // 在实际项目中，可以使用 getColumnIndex 然后 getString/getDouble/getLong
      // 为了通用性，这里简单演示 string 和 number 的获取
      // 注意：ArkTS 中 resultSet.getString() 需要索引
      let index = resultSet.getColumnIndex(col);
      // 简单判断逻辑：id, content, mood, type 是 string，其他是 number
      // 严谨做法是根据 Schema 定义来取
      if (['amount'].includes(col)) {
        row[col] = resultSet.getDouble(index);
      } else if (['create_time', 'update_time', 'is_dirty', 'is_deleted', 'is_completed', 'deadline'].includes(col)) {
        row[col] = resultSet.getLong(index);
      } else {
        row[col] = resultSet.getString(index);
      }
    });
    return row;
  }
}