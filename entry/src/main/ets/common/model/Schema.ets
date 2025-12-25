/**
 * 所有本地记录的基类
 */
export interface BaseRecord {
  id: string;          // UUID
  user_id: string;     // 所属用户 (未登录为 "guest")
  create_time: number; // 创建时间戳
  update_time: number; // 修改时间戳
  is_dirty: number;    // 1=需同步, 0=已同步
  is_deleted: number;  // 1=已删除, 0=正常
}

/**
 * 📝 日记模型
 */
export interface DiaryModel extends BaseRecord {
  title?: string;      // 标题 (可选)
  content: string;     // 内容
  mood: string;        // 心情 (emoji)
  weather?: string;    // 天气 (可选)
  images?: string;     // 图片路径 (JSON 字符串数组)
}

/**
 * 💰 账单模型
 */
export interface BillModel extends BaseRecord {
  amount: number;      // 金额
  type: string;        // 类型 (餐饮、交通...)
  remark?: string;     // 备注
  reminder_id?: number;// 新增：系统提醒ID (用于取消提醒)

}

/**
 * ✅ 待办模型
 */
export interface TodoModel extends BaseRecord {
  content: string;     // 任务内容
  is_completed: number;// 1=完成, 0=未完成
  deadline?: number;   // 截止时间
  reminder_id?: number;// 新增：系统提醒ID (用于取消提醒)
}

/**
 * 统一聚合类型 (用于瀑布流混合展示)
 */
export type FlowItem = DiaryModel | BillModel | TodoModel;

/**
 * 枚举：记录类型 (用于 UI 区分渲染)
 */
export enum RecordType {
  DIARY = 'diary',
  BILL = 'bill',
  TODO = 'todo'
}