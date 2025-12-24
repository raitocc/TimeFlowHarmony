import { UserStore } from '../common/utils/UserStore';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct WelcomePage {

  // 游客通道：直接进入 App
  async enterAsGuest() {
    try {
      await UserStore.setNotFirstOpen();
      this.getUIContext().getRouter().replaceUrl({ url: 'pages/Index' });
    } catch (err) {
      console.error(`[WelcomePage] Guest entry failed: ${(err as BusinessError).message}`);
    }
  }

  // 登录通道：去登录页
  goToLogin() {
    try {
      // 使用 pushUrl，这样用户如果不想登了，还可以按返回键回来
      this.getUIContext().getRouter().pushUrl({ url: 'pages/LoginPage' });
    } catch (err) {
      console.error(`[WelcomePage] Nav to login failed: ${(err as BusinessError).message}`);
    }
  }

  build() {
    Column() {
      Blank().layoutWeight(1)

      Column({ space: 10 }) {
        Image($r('app.media.app_icon'))
          .width(100)
          .height(100)
        Text('TimeFlow').fontSize(24).fontWeight(FontWeight.Bold)
        Text('记录 · 感悟 · 生活').fontSize(14).fontColor(Color.Gray)
      }

      Blank().layoutWeight(1)

      Column({ space: 15 }) {
        // 修改：点击开始旅程 -> 去登录页
        Button('开始旅程 (登录/注册)')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.goToLogin();
          })

        // 修改：点击暂不登录 -> 游客进入
        Text('暂不登录，先逛逛')
          .fontSize(14)
          .fontColor(Color.Gray)
          .onClick(() => {
            this.enterAsGuest();
          })
      }
      .margin({ bottom: 60 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.comp_background_list_card'))
  }
}