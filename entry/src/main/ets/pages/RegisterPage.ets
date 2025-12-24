import { HttpUtil } from '../common/utils/HttpUtil';
import { BusinessError } from '@kit.BasicServicesKit';
import { RegisterForm } from '../common/model/Models';

@Entry
@Component
struct RegisterPage {
  @State email: string = ''
  @State password: string = ''
  @State nickname: string = ''
  @State isLoading: boolean = false

  async handleRegister() {
    // TODO 验证应该更加严格
    if (!this.email || !this.password) {
      this.getUIContext().getPromptAction().showToast({ message: '请完善信息' });
      return;
    }

    this.isLoading = true;
    try {
      // 发送注册请求 (泛型可以是 string，因为后端返回的是 msg)
      await HttpUtil.post<string>('/user/register', {
        email: this.email,
        password: this.password,
        nickname: this.nickname
      } as RegisterForm);

      this.getUIContext().getPromptAction().showToast({ message: '注册成功，请登录' });

      // 注册成功后返回登录页
      this.getUIContext().getRouter().back();

    } catch (err) {
      console.warn(`Register failed: ${(err as BusinessError).message}`);
      this.getUIContext().getPromptAction().showToast({ message: `注册失败: ${(err as BusinessError).message}` });
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 简单顶部栏
      Row() {
        Text('←') // 这里可以用 Image 返回图标
          .fontSize(24)
          .onClick(() => this.getUIContext().getRouter().back())
      }
      .width('100%')
      .padding(20)

      Text('创建新账号')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 40 })
        .width('85%')

      Column({ space: 15 }) {
        TextInput({ placeholder: '邮箱 (作为登录账号)', text: this.email })
          .onChange((val) => this.email = val)
          .width('85%').height(50).backgroundColor('#F5F7FA')

        TextInput({ placeholder: '昵称', text: this.nickname })
          .onChange((val) => this.nickname = val)
          .width('85%').height(50).backgroundColor('#F5F7FA')

        TextInput({ placeholder: '密码', text: this.password })
          .type(InputType.Password)
          .onChange((val) => this.password = val)
          .width('85%').height(50).backgroundColor('#F5F7FA')
      }

      Button(this.isLoading ? '提交中...' : '注 册')
        .width('85%')
        .height(50)
        .margin({ top: 40 })
        .onClick(() => this.handleRegister())
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}