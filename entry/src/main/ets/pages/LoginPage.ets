import { HttpUtil } from '../common/utils/HttpUtil';
import { UserStore } from '../common/utils/UserStore';
import { BusinessError } from '@kit.BasicServicesKit';
import { LoginData, LoginForm } from '../common/model/Models';

@Entry
@Component
struct LoginPage {
  @State email: string = ''
  @State password: string = ''
  @State isLoading: boolean = false

  async handleLogin() {
    if (!this.email || !this.password) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入账号和密码' });
      return;
    }

    this.isLoading = true;
    try {
      // 发送登录请求
      const result = await HttpUtil.post<LoginData>('/user/login', {
        email: this.email,
        password: this.password
      } as LoginForm);

      // 1. 保存 Token
      await UserStore.setToken(result.token);

      // 2. 标记不是第一次打开 (意味着正式成为了用户)
      await UserStore.setNotFirstOpen();

      this.getUIContext().getPromptAction().showToast({ message: '登录成功' });

      // 3. 销毁登录页，跳转到首页 (replaceUrl 防止返回键回到登录页)
      this.getUIContext().getRouter().replaceUrl({ url: 'pages/Index' });

    } catch (err) {
      console.warn(`Login failed: ${(err as BusinessError).message}`);
      this.getUIContext().getPromptAction().showToast({ message: `登录失败: ${(err as BusinessError).message}` });

    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 顶部返回栏 (可选，如果用默认导航栏可以不写)
      Row() {
        Text("←") // 可以换成返回图标
          .width(24).height(24)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .padding(20)

      // 标题
      Text('账号登录')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40, bottom: 10 })
        .width('100%')
        .padding({ left: 30 })

      Text('欢迎回到流年笔记')
        .fontSize(14)
        .fontColor(Color.Gray)
        .width('100%')
        .padding({ left: 30, bottom: 40 })

      // 输入框区域
      Column({ space: 15 }) {
        TextInput({ placeholder: '邮箱', text: this.email })
          .onChange((value) => this.email = value)
          .width('85%')
          .height(50)
          .backgroundColor('#F5F7FA')

        TextInput({ placeholder: '密码', text: this.password })
          .type(InputType.Password)
          .onChange((value) => this.password = value)
          .width('85%')
          .height(50)
          .backgroundColor('#F5F7FA')
      }

      // 登录按钮
      Button(this.isLoading ? '登录中...' : '登 录')
        .width('85%')
        .height(50)
        .margin({ top: 40 })
        .enabled(!this.isLoading)
        .onClick(() => {
          this.handleLogin();
        })

      // 注册跳转
      Row() {
        Text('还没有账号？')
          .fontSize(14)
          .fontColor(Color.Gray)
        Text('立即注册')
          .fontSize(14)
          .fontColor($r('sys.color.font_primary')) // 使用系统主题色
          .fontWeight(FontWeight.Medium)
          .onClick(() => {
            // 🔥 跳转到注册页
            this.getUIContext().getRouter().pushUrl({ url: 'pages/RegisterPage' });
          })
      }
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}