import { UserStore } from '../common/utils/UserStore';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SplashPage {

  // 页面出现时触发
  aboutToAppear(): void {
    this.checkRoute();
  }

  async checkRoute() {
    try {
      // 核心逻辑：查状态
      const isFirst = await UserStore.isFirstOpen();
      const router = this.getUIContext().getRouter(); // API 11+ 推荐写法

      if (isFirst) {
        // 第一次 -> 去欢迎页
        router.replaceUrl({ url: 'pages/WelcomePage' });
      } else {
        // 不是第一次 -> 直接去首页
        router.replaceUrl({ url: 'pages/Index' });
      }
    } catch (err) {
      console.error(`[SplashPage] Route check failed: ${(err as BusinessError).message}`);
      // 降级处理：出错也尝试去首页
      try {
        this.getUIContext().getRouter().replaceUrl({ url: 'pages/Index' });
      } catch (e) {
        console.error('Fatal Error: Navigation failed');
      }
    }
  }

  build() {
    Stack() {
      LoadingProgress()
        .width(50)
        .height(50)
        .color('#666666')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }
}