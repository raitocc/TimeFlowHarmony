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

  static async init(context: common.UIAbilityContext): Promise<void> {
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
        create_time INTEGER,
        update_time INTEGER,
        is_dirty INTEGER DEFAULT 1,
        is_deleted INTEGER DEFAULT 0
      )`;

      if (DBManager.store) {
        await DBManager.store.executeSql(sqlDiary);
        await DBManager.store.executeSql(sqlBill);
        await DBManager.store.executeSql(sqlTodo);

        await DBManager.checkAndSeedData();
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`[DBManager] Init failed: ${error.message}`);
    }
  }

  // ================= 增 / 改 (Upsert) =================

  static async insertOrUpdate(tableName: string, record: BaseRecord): Promise<boolean> {
    if (!DBManager.store) return false;

    if (!record.id) {
      record.id = util.generateRandomUUID(true);
    }

    record.update_time = Date.now();
    record.is_dirty = 1;

    // 🛠️ 严格模式修正：解决 BaseRecord 无法转换为 Record 的问题
    // 方法：先序列化再反序列化，生成一个纯粹的 Object，这样就可以安全地断言为 Record 类型了
    // 这是一个 ArkTS 开发中处理 Interface -> Map 转换的常用技巧
    const jsonStr = JSON.stringify(record);
    const recordMap = JSON.parse(jsonStr) as Record<string, Object>;

    // 1. 创建空 bucket
    const valueBucket: relationalStore.ValuesBucket = {};
    const keys = Object.keys(recordMap);

    // 2. 遍历属性并赋值
    for (const key of keys) {
      const val = recordMap[key];
      // 数据库不支持 undefined，必须过滤
      if (val !== undefined && val !== null) {
        // 显式断言为 ValueType，这是 RdbStore 要求的类型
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

  // ================= 删 (Logical Delete) =================

  static async deleteLogical(tableName: string, id: string): Promise<boolean> {
    if (!DBManager.store) return false;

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
    if (!DBManager.store) return [];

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

  private static async checkAndSeedData() {
    if (!DBManager.store) return;

    let predicates = new relationalStore.RdbPredicates('local_diary');
    let resultSet = await DBManager.store.query(predicates);
    if (resultSet.rowCount > 0) {
      resultSet.close();
      return;
    }
    resultSet.close();

    console.info('[DBManager] Seeding sample data...');
    const now = Date.now();

    const diary1: DiaryModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      content: '今天路过珞珈山，樱花虽然还没开，但风里已经有了春天的味道。🌸 期待下个月的樱花节！',
      mood: 'happy',
      weather: 'sunny',
      create_time: now,
      update_time: now,
      is_dirty: 1,
      is_deleted: 0
    };
    const diary2: DiaryModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      content: '今天天气不错，去图书馆看了会书，感觉收获颇丰。',
      mood: 'peaceful',
      weather: 'sunny',
      create_time: now - 86400000,
      update_time: now - 86400000,
      is_dirty: 1,
      is_deleted: 0
    };

    const diary3: DiaryModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      content: '晚上和室友一起煮火锅，聊得很开心，感觉生活很美好。',
      mood: 'happy',
      weather: 'cloudy',
      create_time: now - 172800000,
      update_time: now - 172800000,
      is_dirty: 1,
      is_deleted: 0
    };

    const diary4: DiaryModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      content: '今天下雨了，宅在宿舍看电影，难得放松一下。',
      mood: 'relaxed',
      weather: 'rainy',
      create_time: now - 259200000,
      update_time: now - 259200000,
      is_dirty: 1,
      is_deleted: 0
    };


    const bill1: BillModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      amount: 28.5,
      type: '餐饮',
      remark: '梅园食堂麻辣烫',
      create_time: now - 3600000,
      update_time: now - 3600000,
      is_dirty: 1,
      is_deleted: 0
    };

    const todo1: TodoModel = {
      id: util.generateRandomUUID(true),
      user_id: 'guest',
      content: '完成软件工程大作业 PRD 文档',
      is_completed: 0,
      deadline: now + 86400000 * 3,
      create_time: now - 7200000,
      update_time: now - 7200000,
      is_dirty: 1,
      is_deleted: 0
    };

    // 使用 insertOrUpdate 替代直接的 store.insert，复用上面的转换逻辑
    await DBManager.insertOrUpdate('local_diary', diary1);
    await DBManager.insertOrUpdate('local_diary', diary2);
    await DBManager.insertOrUpdate('local_diary', diary3);
    await DBManager.insertOrUpdate('local_diary', diary4);
    await DBManager.insertOrUpdate('local_bill', bill1);
    await DBManager.insertOrUpdate('local_todo', todo1);

    console.info('[DBManager] Seed data inserted!');
  }
}