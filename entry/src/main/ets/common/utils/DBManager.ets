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


  // ==== 根据 ID 查询单条记录 (用于详情页刷新) ====
  static async queryById<T>(tableName: string, id: string): Promise<T | null> {
    if (!DBManager.store) return null;

    let predicates = new relationalStore.RdbPredicates(tableName);
    predicates.equalTo('id', id);
    predicates.equalTo('is_deleted', 0); // 确保没被删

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

    // 1) 检查 local_diary 是否已有数据（有就不再 seed）
    const predicates = new relationalStore.RdbPredicates('local_diary');
    const resultSet = await DBManager.store.query(predicates);
    const hasData = resultSet.rowCount > 0;
    resultSet.close();
    if (hasData) return;

    console.info('[DBManager] Seeding sample data...');
    const now = Date.now();

    // 2) 生成约 12 条数据：日记 7 + 账单 3 + 待办 2
    //    时间线覆盖最近 3~4 天（含少量“未来截止时间”的 todo）
    const diaries: DiaryModel[] = [
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '清晨走过珞珈山，风很轻，脑子也很清醒。今天想把事情一件件做完😊',
        mood: 'calm',
        weather: 'sunny',
        create_time: now - 86400000 * 4 + 3600000 * 8, // 4天前 8:00
        update_time: now - 86400000 * 4 + 3600000 * 8,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '下午突然有点丧，计划被打乱了😢 但还是把最重要的任务推进了一点点。',
        mood: 'sad',
        weather: 'cloudy',
        create_time: now - 86400000 * 3 + 3600000 * 15, // 3天前 15:00
        update_time: now - 86400000 * 3 + 3600000 * 15,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '晚上和室友一起煮火锅，聊得很开心，感觉生活很美好😊',
        mood: 'happy',
        weather: 'cloudy',
        create_time: now - 86400000 * 3 + 3600000 * 20, // 3天前 20:00
        update_time: now - 86400000 * 3 + 3600000 * 20,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '今天下雨了，宅在宿舍看电影，整个人都慢下来了🌿',
        mood: 'calm',
        weather: 'rainy',
        create_time: now - 86400000 * 2 + 3600000 * 11, // 2天前 11:00
        update_time: now - 86400000 * 2 + 3600000 * 11,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '写代码写到一半突然报错，差点气炸😡 冷静下来后发现是个小拼写问题……',
        mood: 'angry',
        weather: 'rainy',
        create_time: now - 86400000 * 2 + 3600000 * 22, // 2天前 22:00
        update_time: now - 86400000 * 2 + 3600000 * 22,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '今天天气不错，去图书馆看了会书，感觉收获颇丰🌿',
        mood: 'calm',
        weather: 'sunny',
        create_time: now - 86400000 + 3600000 * 10, // 1天前 10:00
        update_time: now - 86400000 + 3600000 * 10,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '今天路过珞珈山，樱花虽然还没开，但风里已经有了春天的味道🌸 期待樱花季！',
        mood: 'happy',
        weather: 'sunny',
        create_time: now - 3600000 * 2, // 今天 2小时前
        update_time: now - 3600000 * 2,
        is_dirty: 1,
        is_deleted: 0
      }
    ];

    const bills: BillModel[] = [
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        amount: 28.5,
        type: '餐饮',
        remark: '梅园食堂麻辣烫',
        create_time: now - 3600000, // 1小时前
        update_time: now - 3600000,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        amount: 12.0,
        type: '交通',
        remark: '地铁出行',
        create_time: now - 86400000 * 2 + 3600000 * 18, // 2天前傍晚
        update_time: now - 86400000 * 2 + 3600000 * 18,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        amount: 9.9,
        type: '购物',
        remark: '自习用文具',
        create_time: now - 86400000 * 3 + 3600000 * 12, // 3天前中午
        update_time: now - 86400000 * 3 + 3600000 * 12,
        is_dirty: 1,
        is_deleted: 0
      }
    ];

    const todos: TodoModel[] = [
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '完成软件工程大作业 PRD 文档',
        is_completed: 0,
        deadline: now + 86400000 * 3, // 3天后
        create_time: now - 7200000, // 2小时前
        update_time: now - 7200000,
        is_dirty: 1,
        is_deleted: 0
      },
      {
        id: util.generateRandomUUID(true),
        user_id: 'guest',
        content: '整理本周学习笔记并提交实验报告',
        is_completed: 0,
        deadline: now + 86400000 * 2 + 3600000 * 6, // 2天后+6小时
        create_time: now - 86400000 + 3600000 * 19, // 1天前晚上
        update_time: now - 86400000 + 3600000 * 19,
        is_dirty: 1,
        is_deleted: 0
      }
    ];

    // 3) 写入（复用 insertOrUpdate 的转换逻辑）
    for (const d of diaries) {
      await DBManager.insertOrUpdate('local_diary', d);
    }
    for (const b of bills) {
      await DBManager.insertOrUpdate('local_bill', b);
    }
    for (const t of todos) {
      await DBManager.insertOrUpdate('local_todo', t);
    }

    console.info('[DBManager] Seed data inserted!');
  }

}