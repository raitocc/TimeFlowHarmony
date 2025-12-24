import { LoginData } from '../common/model/ResponseModel';
import { HttpUtil } from '../common/utils/HttpUtil';
import { UserStore } from '../common/utils/UserStore';

@Entry
@Component
struct Index {
  // 🔗 链接到全局状态。注意：这里不需要赋初值，它会从 AppStorage 取
  @StorageLink('token') currentToken: string = '';

  build() {
    Column({ space: 20 }) {
      // 1. 根据 Token 显示不同内容
      if (this.currentToken) {
        Text(`已登录！Token: ${this.currentToken}`)
          .fontSize(20)
          .fontColor(Color.Green)
      } else {
        Text("未登录 - 游客模式")
          .fontSize(20)
          .fontColor(Color.Gray)
      }

      // 2. 模拟登录按钮
      Button("🚀 测试严谨模式登录")
        .onClick(async () => {
          try {
            // 不再是 any，编辑器会自动提示 .token, .nickname 等字段
            let result = await HttpUtil.post<LoginData>("/user/login", {
              "email": "string",
              "password": "string"
            });

            console.info("登录成功，昵称:", result.nickname); // 有提示了！
            UserStore.setToken(result.token);

          } catch (error) {
            console.error("登录失败", JSON.stringify(error));
          }
        })

      // 3. 模拟退出按钮
      Button("退出登录 (清除Token)")
        .onClick(() => {
          UserStore.setToken(""); // 存空字符串
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}