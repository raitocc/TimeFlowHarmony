import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';

const PREF_NAME = 'timeflow_pref';
const KEY_TOKEN = 'jwt_token';
const KEY_FIRST_OPEN = 'is_first_open';

/**
 * 用户本地存储管理类
 * 负责 Token 和 首次打开状态的持久化
 */
export class UserStore {
  // 持有上下文，用于读写文件
  private static context: common.UIAbilityContext | null = null;

  /**
   * 初始化 (在 EntryAbility 中调用)
   */
  static init(context: common.UIAbilityContext): void {
    UserStore.context = context;
    // 启动时同步一次 Token 到内存状态
    // 使用 .catch 处理潜在的 Promise 错误，消除 Lint 警告
    UserStore.getToken().then((token) => {
      AppStorage.setOrCreate<string>('token', token);
    }).catch((err: BusinessError) => {
      console.error(`[UserStore] Init failed: ${err.message}`);
    });
  }

  /**
   * 获取 Preferences 实例 (私有方法)
   */
  private static async getPref(): Promise<dataPreferences.Preferences> {
    if (!UserStore.context) {
      throw new Error('UserStore not initialized! Call init() in EntryAbility first.');
    }
    return dataPreferences.getPreferences(UserStore.context, PREF_NAME)
      .catch((err: BusinessError) => {
        console.error(`[UserStore] Failed to get preferences: ${err.message}`);
        throw new Error('Failed to access local storage');
      });

  }

  // ================= 业务方法 =================

  static async setToken(token: string): Promise<void> {
    try {
      const pref = await UserStore.getPref();
      await pref.put(KEY_TOKEN, token);
      await pref.flush(); // 必须刷盘
      // 更新全局状态，UI会自动响应
      AppStorage.setOrCreate<string>('token', token);
    } catch (err) {
      console.error(`[UserStore] Failed to save token: ${(err as BusinessError).message}`);
    }
  }

  static async getToken(): Promise<string> {
    try {
      const pref = await UserStore.getPref();
      // 严格类型断言: preferences.get 返回 ValueType，需断言为 string
      const token = await pref.get(KEY_TOKEN, '') as string;
      return token;
    } catch (e) {
      console.error(`[UserStore] Failed to get token: ${(e as BusinessError).message}`);
      return '';
    }
  }

  /**
   * 检查是否首次打开 App
   */
  static async isFirstOpen(): Promise<boolean> {
    // return true;
    try {
      const pref = await UserStore.getPref();
      // 默认为 true
      return await pref.get(KEY_FIRST_OPEN, true) as boolean;
    } catch (e) {
      return true;
    }
  }

  static async setNotFirstOpen(): Promise<void> {
    try {
      const pref = await UserStore.getPref();
      await pref.put(KEY_FIRST_OPEN, false);
      await pref.flush();
    } catch (err) {
      console.error(`[UserStore] Failed to set flag: ${(err as BusinessError).message}`);
    }
  }
}