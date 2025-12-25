@Entry
@Component
struct WidgetCard {
  @LocalStorageProp('dateStr') dateStr: string = '12月25日';
  @LocalStorageProp('todoCount') todoCount: number = 3;
  @LocalStorageProp('expenseStr') expenseStr: string = '¥58';
  @LocalStorageProp('moodEmoji') moodEmoji: string = '😊';

  build() {
    Stack() {
      // 1. 背景层
      // LinearGradient({
      //   direction: GradientDirection.RightBottom,
      //   colors: [['#FFFFFF', 0.0], ['#EEF2FF', 1.0]]
      // })
      //   .width('100%')
      //   .height('100%')

      // 装饰光斑
      Circle({ width: 80, height: 80 })
        .fill('rgba(199, 210, 254, 0.3)')
        .position({ x: '60%', y: '-10%' })
        .blur(20)

      // 2. 内容层
      Column() {
        // --- Header ---
        // 头部点击区域：点击头部或空白处回首页
        // 🛠️ 替换为 FormLink：点击直接回首页
        FormLink({
          action: "router",
          abilityName: "EntryAbility",
          params: { targetPage: 'pages/Index' }
        }) {
          Row() {
            Column() {
              Text('TODAY')
                .fontSize(10)
                .fontColor('#9CA3AF')
                .fontWeight(FontWeight.Bold)
              Text(this.dateStr)
                .fontSize(14)
                .fontColor('#1F2937')
                .fontWeight(FontWeight.Bolder)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)

            Blank()

            Text(this.moodEmoji)
              .fontSize(18)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
        }
        .width('100%')
        .backgroundColor(Color.Transparent)

        // --- Core Data (Grid Layout) ---
        Row({ space: 8 }) {
          // 🟢 待办块 -> 点击跳转 AddPage (Tab 2)
          // 🛠️ 替换为 FormLink
          FormLink({
            action: "router",
            abilityName: "EntryAbility",
            params: {
              targetPage: 'pages/Index',
              jumpTo: 'pages/AddPage',
              jumpTab: 2
            }
          }) {
            Column() {
              Text('待办')
                .fontSize(10)
                .fontColor('#9CA3AF')
              Row({ space: 2 }) {
                Text(this.todoCount.toString())
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2937')
                Circle({ width: 6, height: 6 }).fill('#4ADE80').margin({ top: 4 })
              }
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          }
          .layoutWeight(1)
          .height(56)
          .backgroundColor('rgba(249, 250, 251, 0.8)')
          .borderRadius(12)
          .border({ width: 1, color: 'rgba(243, 244, 246, 1)' })

          // 🟠 消费块 -> 点击跳转 AddPage (Tab 1)
          // 🛠️ 替换为 FormLink
          FormLink({
            action: "router",
            abilityName: "EntryAbility",
            params: {
              targetPage: 'pages/Index',
              jumpTo: 'pages/AddPage',
              jumpTab: 1
            }
          }) {
            Column() {
              Text('消费')
                .fontSize(10)
                .fontColor('#9CA3AF')
              Row({ space: 2 }) {
                Text(this.expenseStr)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#1F2937')
                Circle({ width: 6, height: 6 }).fill('#FB923C').margin({ top: 4 })
              }
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
          }
          .layoutWeight(1)
          .height(56)
          .backgroundColor('rgba(249, 250, 251, 0.8)')
          .borderRadius(12)
          .border({ width: 1, color: 'rgba(243, 244, 246, 1)' })
        }
        .width('100%')
        .margin({ top: 12 })

        // --- Quick Action Button ---
        // 🔵 底部按钮 -> 点击跳转 AddPage (Tab 0)
        // 🛠️ 替换为 FormLink
        FormLink({
          action: "router",
          abilityName: "EntryAbility",
          params: {
            targetPage: 'pages/Index',
            jumpTo: 'pages/AddPage',
            jumpTab: 0
          }
        }) {
          Row() {
            Text('记一笔...')
              .fontSize(10)
              .fontColor('#6B7280')
              .fontWeight(FontWeight.Medium)

            Blank()

            Stack() {
              Circle({ width: 20, height: 20 }).fill('#1F2937')
              Text('+')
                .fontSize(14)
                .fontColor(Color.White)
                .fontWeight(FontWeight.Lighter)
                .offset({ y: -1 })
            }
          }
          .width('100%')
          .height('100%')
          .alignItems(VerticalAlign.Center)
          .padding({ left: 12, right: 6 })
        }
        .width('100%')
        .height(32)
        .backgroundColor('rgba(0, 0, 0, 0.03)')
        .borderRadius(16)
        .margin({ top: 8 })

      }
      .padding(12)
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}