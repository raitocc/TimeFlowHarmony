import { MOOD_LIST, WEATHER_LIST } from '../../common/constants/AppConstants';
import { DateTimePicker } from '../DateTimePicker';

@Component
export struct DiaryForm {
  @Link time: Date;
  @Link content: string;
  @Link mood: string;
  @Link weather: string;

  build() {
    Column({ space: 16 }) {
      // 顶部工具栏：时间、心情、天气
      Column({ space: 12 }) {
        DateTimePicker({ title: '记录时间', date: $time })

        Divider().color('#F3F4F6')

        // 拆分为两行，彻底解决挤压问题
        Column({ space: 12 }) {
          // 1. 心情选择栏
          Row() {
            Text('心情').fontSize(14).fontColor('#6B7280').width(40)
            List({ space: 8 }) {
              ForEach(MOOD_LIST, (item: Record<string, string>) => {
                ListItem() {
                  Text(item.emoji as string)
                    .fontSize(22)
                    .padding(6)
                    .backgroundColor(this.mood === item.key ? '#FFF9C4' : 'transparent')
                    .borderRadius(8)
                    .scale({ x: this.mood === item.key ? 1.2 : 1, y: this.mood === item.key ? 1.2 : 1 })
                    .animation({ duration: 200 })
                    .onClick(() => this.mood = item.key as string)
                }
              })
            }
            .listDirection(Axis.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
          }
          .width('100%')

          Divider().color('#F3F4F6')

          // 2. 天气选择栏
          Row() {
            Text('天气').fontSize(14).fontColor('#6B7280').width(40)
            List({ space: 4 }) {
              ForEach(WEATHER_LIST, (item: Record<string, string>) => {
                ListItem() {
                  Text(item.emoji as string)
                    .fontSize(18)
                    .padding(6)
                    .backgroundColor(this.weather === item.key ? '#E0F2FE' : 'transparent')
                    .borderRadius(8)
                    .opacity(this.weather === item.key ? 1 : 0.5)
                    .onClick(() => this.weather = item.key as string)
                }
              })
            }
            .listDirection(Axis.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
          }
          .width('100%')
        }
        .width('100%')
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 大文本框 (信纸风格)
      TextArea({ placeholder: '今天发生了什么...', text: this.content })
        .height(360)
        .fontSize(16)
        .lineHeight(24)
        .backgroundColor('#FEFBF6')
        .borderRadius(16)
        .padding(16)
        .onChange((val) => this.content = val)
    }
    .padding(20)
  }
}