import { BaseRecord } from '../common/model/Schema';

export interface CardProps extends BaseRecord {
  title?: string;
  content?: string;
  mood?: string;
  weather?: string;
  images?: string;
  amount?: number;
  type?: string;
  remark?: string;
  is_completed?: number;
  deadline?: number;
}

// 🎨 颜色配置
const COLOR_GREEN_400 = '#4ADE80'; // 待办未完成边框
const COLOR_GRAY_300 = '#D1D5DB';  // 待办已完成边框
const COLOR_DIARY_WARM_BG = '#FFF9C4'; // 暖色背景 (Happy/Excited)
const COLOR_DIARY_COOL_BG = '#E3F2FD'; // 冷色背景 (Sad/Calm)
const COLOR_ORANGE_50 = '#FFF7ED'; // 账单图标背景

// 😃 心情 Emoji 映射
function getMoodEmoji(mood: string): string {
  const map: Record<string, string> = {
    'happy': '😊',
    'sad': '😔',
    'calm': '🌿',
    'angry': '😠',
    'excited': '😆'
  };
  return map[mood] || '😐'; // 默认
}

// 🌦️ 天气图标映射
function getWeatherIcon(weather?: string): string {
  if (!weather) return '';
  const map: Record<string, string> = {
    'sunny': '☀️',
    'rainy': '🌧️',
    'cloudy': '☁️',
    'windy': '🍃',
    'snowy': '❄️'
  };
  return map[weather] || '🌤️';
}

// 🎨 获取心情背景色
function getMoodColor(mood: string): string {
  if (['happy', 'excited', 'proud'].includes(mood)) {
    return COLOR_DIARY_WARM_BG;
  }
  return COLOR_DIARY_COOL_BG;
}

// 🕒 时间格式化 (时:分)
function formatTime(timestamp: number): string {
  if (!timestamp) return '';
  const date = new Date(timestamp);
  return `${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
}

// 📅 日期+时间格式化 (用于 DDL)
function formatDateTime(timestamp: number): string {
  if (!timestamp) return '';
  const date = new Date(timestamp);
  const m = (date.getMonth() + 1).toString().padStart(2, '0');
  const d = date.getDate().toString().padStart(2, '0');
  const h = date.getHours().toString().padStart(2, '0');
  const min = date.getMinutes().toString().padStart(2, '0');
  return `${m}月${d}日 ${h}:${min}`;
}

// 📦 通用卡片容器样式
@Styles function cardStyle() {
  .width('100%')
  .backgroundColor(Color.White)
  .borderRadius(12)
  .shadow({ radius: 4, color: '#0D000000', offsetY: 2 })
  .margin({ bottom: 8 })
}

// 1. ✅ 待办卡片 (布局优化：边框移至顶部)
@Component
export struct TodoCard {
  @Prop item: CardProps;
  onCheckClick?: () => void;

  build() {
    Row() {
      // 左侧内容区
      Column() {
        // 标题
        Text(this.item.content || '')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.item.is_completed ? '#9CA3AF' : '#1F2937')
          .decoration({ type: this.item.is_completed ? TextDecorationType.LineThrough : TextDecorationType.None, color: '#9CA3AF' })
          .margin({ bottom: 8 })
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        // 底部信息栏 (垂直排列)
        Column({ space: 4 }) {
          // 1. 创建时间 🕒
          Text(`创建于 ${formatTime(this.item.create_time)}`)
            .fontSize(10)
            .fontColor('#9CA3AF')

          // 2. DDL 截止时间 (单独一行，不挤)
          if (this.item.deadline) {
            Row({ space: 4 }) {
              if (!this.item.is_completed) {
                Text('⏰').fontSize(10)
              }
              Text(`${formatDateTime(this.item.deadline)}`)
                .fontSize(10)
                .fontColor(!this.item.is_completed ? '#F87171' : '#D1D5DB') // 未完成显示红色
                .fontWeight(!this.item.is_completed ? FontWeight.Medium : FontWeight.Normal)
            }
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
      .layoutWeight(1) // 占满左侧剩余空间
      .padding(12)

      // 右侧：打钩圆圈
      Column() {
        Stack() {
          Circle({ width: 24, height: 24 })
            .fill(this.item.is_completed ? '#DCFCE7' : Color.Transparent)
            .stroke(this.item.is_completed ? '#BBF7D0' : '#E5E7EB')
            .strokeWidth(1)

          if (this.item.is_completed) {
            Text('✔').fontSize(12).fontColor('#16A34A')
          }
        }
        .onClick((event) => {
          if (this.onCheckClick) {
            this.onCheckClick();
          }
        })
        .hitTestBehavior(HitTestMode.Block)
      }
      .padding({ right: 12 })
      .justifyContent(FlexAlign.Center)
    }
    .cardStyle()
    // ✨✨✨ 核心修改：边框从左边移到上面 ✨✨✨
    .border({
      width: { top: 3 },
      color: { top: this.item.is_completed ? COLOR_GRAY_300 : COLOR_GREEN_400 }
    })
  }
}

// 2. 💰 账单卡片
@Component
export struct BillCard {
  @Prop item: CardProps;

  build() {
    Column() {
      Row({ space: 6 }) {
        Stack() {
          Circle({ width: 24, height: 24 }).fill(COLOR_ORANGE_50)
          Text('💰').fontSize(12)
        }
        Text(this.item.type || '其他')
          .fontSize(10)
          .fontColor('#9CA3AF')
          .fontWeight(FontWeight.Medium)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Text(`¥${Math.abs(this.item.amount || 0).toFixed(1)}`)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1F2937')

      if (this.item.remark) {
        Text(this.item.remark)
          .fontSize(10)
          .fontColor('#6B7280')
          .margin({ top: 4 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      Text(formatTime(this.item.create_time))
        .fontSize(10)
        .fontColor('#9CA3AF')
        .margin({ top: 8 })
        .width('100%')
        .textAlign(TextAlign.Start)
    }
    .cardStyle()
    .padding(12)
    .alignItems(HorizontalAlign.Start)
  }
}

// 3. 📝 日记卡片
@Component
export struct DiaryCard {
  @Prop item: CardProps;

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        Rect()
          .width('100%')
          .height(64)
          .fill(getMoodColor(this.item.mood || ''))

        if (this.item.weather) {
          Text(getWeatherIcon(this.item.weather))
            .fontSize(28)
            .opacity(0.9)
        } else {
          Text('☀️')
            .fontSize(28)
            .opacity(0.5)
        }
      }
      .width('100%')
      .height(64)
      .margin({ bottom: 8 })

      Column() {
        Text(this.item.content || '')
          .fontSize(12)
          .fontColor('#374151')
          .lineHeight(18)
          .maxLines(4)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ bottom: 8 })

        Row() {
          Text(formatTime(this.item.create_time))
            .fontSize(10)
            .fontColor('#9CA3AF')
          Blank()
          Row({ space: 4 }) {
            Text(getMoodEmoji(this.item.mood || '')).fontSize(10)
            Text(this.item.mood || 'mood')
              .fontSize(10)
              .fontColor('#9CA3AF')
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .padding({ left: 12, right: 12, bottom: 12 })
    }
    .cardStyle()
    .clip(true)
  }
}