import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { UserStore } from '../common/utils/UserStore';
import { DBManager } from '../common/utils/DBManager';
import BuildProfile from 'BuildProfile';
import { notificationManager } from '@kit.NotificationKit';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }

    // 1. 初始化本地存储 (Preferences)
    UserStore.init(this.context);

    // 2. 初始化数据库 (SQLite)
    // 异步操作，但不需要 await 阻塞启动，在后台建表
    DBManager.init(this.context);

    // 🔥 拦截冷启动参数
    this.handleWidgetRoute(want);

    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 推荐在 DEBUG 模式下使用 - 动态加载。
    // if (BuildProfile.DEBUG) {
    //   DebugDB.initialize(this.context);
    // }

    this.requestNotificationPermission();


    windowStage.loadContent('pages/SplashPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }
  // 🔥 2. 热启动处理（APP已在后台时触发）
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('[EntryAbility] onNewWant triggered');
    this.handleWidgetRoute(want);
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  // ✨ 申请通知权限的辅助方法
  async requestNotificationPermission() {
    try {
      const isEnabled = await notificationManager.isNotificationEnabled();
      if (!isEnabled) {
        console.info('[EntryAbility] Notification disabled, requesting permission...');
        // 弹窗请求用户授权
        await notificationManager.requestEnableNotification(this.context);
      } else {
        console.info('[EntryAbility] Notification already enabled.');
      }
    } catch (err) {
      console.error(`[EntryAbility] Request notification failed: ${err.message}`);
    }
  }

  // 🚀 处理卡片跳转参数的逻辑
  handleWidgetRoute(want: Want) {
    console.info(`[EntryAbility] handleWidgetRoute: ${JSON.stringify(want.parameters)}`);

    // ⚠️ 关键点：postCardAction 传过来的 params 是一个 JSON 字符串，放在 'params' 字段里
    if (want.parameters && want.parameters['params']) {
      try {
        // 1. 取出 JSON 字符串
        const paramsStr = want.parameters['params'] as string;
        // 2. 解析成对象
        const parsedParams = JSON.parse(paramsStr) as Record<string, Object>;

        // 3. 获取你的业务参数
        const jumpTo = parsedParams['jumpTo'] as string;
        const jumpTab = parsedParams['jumpTab'] as number;

        console.info(`[EntryAbility] Widget Parsing Success -> JumpTo: ${jumpTo}, Tab: ${jumpTab}`);

        if (jumpTo || jumpTab !== undefined) {
          // 存入 AppStorage
          if (jumpTo) AppStorage.setOrCreate('widgetJumpTo', jumpTo);
          if (jumpTab !== undefined) AppStorage.setOrCreate('widgetJumpTab', jumpTab);
        }
      } catch (e) {
        console.error(`[EntryAbility] JSON Parse Error: ${e}`);
      }
    }
  }
}