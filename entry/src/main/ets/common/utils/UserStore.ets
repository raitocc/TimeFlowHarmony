import dataPreferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';

const PREF_NAME = 'timeflow_pref';
const KEY_TOKEN = 'jwt_token';
const KEY_FIRST_OPEN = 'is_first_open';
const KEY_LAST_SYNC_TIME = 'last_sync_time'; // 新增 key

/**
 * 用户本地存储管理类
 * 负责 Token、首次打开状态、同步时间的持久化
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
      AppStorage.setOrCreate<string>('token', token);
    } catch (err) {
      console.error(`[UserStore] Failed to save token: ${(err as BusinessError).message}`);
    }
  }

  static async getToken(): Promise<string> {
    try {
      const pref = await UserStore.getPref();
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
    try {
      const pref = await UserStore.getPref();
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

  // ================= 🆕 同步时间管理 =================

  /**
   * 获取上次同步的时间戳
   */
  static async getLastSyncTime(): Promise<number> {
    try {
      const pref = await UserStore.getPref();
      // 默认为 0，表示从未同步过
      const time = await pref.get(KEY_LAST_SYNC_TIME, 0) as number;
      return time;
    } catch (e) {
      console.error(`[UserStore] Failed to get last sync time: ${(e as BusinessError).message}`);
      return 0;
    }
  }

  /**
   * 更新上次同步的时间戳
   */
  static async setLastSyncTime(time: number): Promise<void> {
    try {
      const pref = await UserStore.getPref();
      await pref.put(KEY_LAST_SYNC_TIME, time);
      await pref.flush();
      console.info(`[UserStore] Last sync time updated: ${time}`);
    } catch (err) {
      console.error(`[UserStore] Failed to set last sync time: ${(err as BusinessError).message}`);
    }
  }
}