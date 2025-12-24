import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';

// 定义文件名，类似数据库名
const PREF_NAME = 'user_prefs';
const KEY_TOKEN = 'jwt_token';

export class UserStore {
  // 保存上下文，后续读写文件需要它
  static context: common.UIAbilityContext;

  // 1. 初始化方法：在 App 启动时调用一次
  static async init(context: common.UIAbilityContext) {
    UserStore.context = context;
    // 获取实例
    const pref = await dataPreferences.getPreferences(context, PREF_NAME);
    // 读取 Token，如果没有就是空字符串
    const token = await pref.get(KEY_TOKEN, '') as string;

    // 🔥 核心：把读到的结果放到全局变量 AppStorage 里
    // 这样整个 App 的 UI 都能通过 @StorageLink('token') 拿到它
    AppStorage.SetOrCreate('token', token);
    console.info('UserStore 初始化完成，当前Token:', token);
  }

  // 2. 保存 Token (模拟登录成功)
  static async setToken(token: string) {
    const pref = await dataPreferences.getPreferences(UserStore.context, PREF_NAME);
    // 写入内存对象
    await pref.put(KEY_TOKEN, token);
    // 💾 刷入硬盘 (必须调用 flush 否则杀后台就丢了)
    await pref.flush();

    // 更新全局状态，通知 UI 刷新
    AppStorage.Set('token', token);
  }

  // 3. 只有内存读不到时才调用的方法 (一般用 AppStorage 就够了)
  static async getTokenFromDisk() {
    const pref = await dataPreferences.getPreferences(UserStore.context, PREF_NAME);
    return await pref.get(KEY_TOKEN, '') as string;
  }
}