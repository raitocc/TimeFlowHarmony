import { DateTimePicker } from '../DateTimePicker';

@Component
export struct TodoForm {
  @Link createTime: Date;
  @Link content: string;
  @Link hasDeadline: boolean;
  @Link deadline: Date;

  build() {
    Column({ space: 16 }) {
      // 创建时间
      Column() {
        DateTimePicker({ title: '创建时间', date: $createTime })
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 输入框卡片
      Column() {
        TextArea({ placeholder: '准备做什么？', text: this.content })
          .height(100)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .backgroundColor(Color.Transparent)
          .onChange((val) => this.content = val)
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 截止时间卡片
      Column() {
        Row() {
          Row({ space: 8 }) {
            Text('⏰').fontSize(18)
            Column() {
              Text('设置截止时间').fontSize(16).fontColor('#1F2937')
              Text('开启后将在到期时提醒').fontSize(12).fontColor('#9CA3AF')
            }.alignItems(HorizontalAlign.Start)
          }

          Blank()

          Toggle({ type: ToggleType.Switch, isOn: this.hasDeadline })
            .selectedColor('#673AB7')
            .onChange((isOn) => {
              animateTo({ duration: 200 }, () => {
                this.hasDeadline = isOn
              })
            })
        }
        .width('100%')
        .padding(4)

        if (this.hasDeadline) {
          Divider().color('#F3F4F6').margin({ top: 12, bottom: 12 })
          DateTimePicker({ title: '选择时间', date: $deadline })
        }
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })
    }
    .padding(20)
  }
}