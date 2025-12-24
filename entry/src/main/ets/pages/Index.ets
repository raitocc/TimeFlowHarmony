import { LoginData, LoginForm } from '../common/model/Models';
import { HttpUtil } from '../common/utils/HttpUtil';

@Entry
@Component
struct Index {
  @StorageLink('token') currentToken: string = '';

  build() {
    Column({ space: 20 }) {
      // 顶部栏
      Row() {
        Text('TimeFlow')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
        Blank()
        if (this.currentToken) {
          Text('☁️ 已同步').fontSize(14).fontColor(Color.Green)
        } else {
          Text('未登录').fontSize(14).fontColor(Color.Gray)
        }
      }
      .width('100%')
      .padding(20)

      Divider()

      // 瀑布流列表
      // 修复警告：List 在 Column 中必须有明确的高度策略
      List() {
        ListItem() {
          Text("这里是瀑布流内容区...").fontSize(18).padding(20)
        }
      }
      .width('100%')
      .height('60%')

      // 测试按钮
      Button("模拟登录 (测试)")
        .onClick(async () => {
          try {
            const result = await HttpUtil.post<LoginData>('/user/login', {
              email: 'test_student@whu.edu.cn',
              password: 'password123'
            } as LoginForm);

            console.info('登录成功:', result.token);
          } catch (e) {
            console.error('登录失败');
          }
        })
        .margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
  }
}