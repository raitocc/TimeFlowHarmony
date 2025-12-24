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
      Button("模拟登录 (写入Token)")
        .onClick(() => {
          // 假装从后端拿到了 "abcdefg"
          UserStore.setToken("abcdefg_fake_token_123");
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