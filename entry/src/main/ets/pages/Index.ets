import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel, RecordType, BaseRecord } from '../common/model/Schema';
import { BusinessError } from '@kit.BasicServicesKit';

const COLOR_BILL_BG = '#E8F5E9';

// 显式扩展接口，包含 _type
interface FlowItemWithType extends BaseRecord {
  _type: string;
  // 可选属性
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

@Entry
@Component
struct Index {
  @StorageLink('token') currentToken: string = '';
  @State flowData: FlowItemWithType[] = [];
  @State isLoading: boolean = true;

  async onPageShow() {
    await this.loadData();
  }

  async loadData() {
    this.isLoading = true;
    try {
      const diaries = await DBManager.queryAll<DiaryModel>('local_diary');
      const bills = await DBManager.queryAll<BillModel>('local_bill');
      const todos = await DBManager.queryAll<TodoModel>('local_todo');

      // 🛠️ 严格模式修正：禁止使用 ...spread，改为手动赋值
      // 虽然繁琐，但是符合 arkts-no-spread 和 arkts-no-untyped-obj-literals 规则

      const list1: FlowItemWithType[] = diaries.map((d): FlowItemWithType => {
        return {
          _type: RecordType.DIARY,
          id: d.id,
          user_id: d.user_id,
          create_time: d.create_time,
          update_time: d.update_time,
          is_dirty: d.is_dirty,
          is_deleted: d.is_deleted,
          content: d.content,
          mood: d.mood,
          weather: d.weather,
          images: d.images
        };
      });

      const list2: FlowItemWithType[] = bills.map((b): FlowItemWithType => {
        return {
          _type: RecordType.BILL,
          id: b.id,
          user_id: b.user_id,
          create_time: b.create_time,
          update_time: b.update_time,
          is_dirty: b.is_dirty,
          is_deleted: b.is_deleted,
          amount: b.amount,
          type: b.type,
          remark: b.remark
        };
      });

      const list3: FlowItemWithType[] = todos.map((t): FlowItemWithType => {
        return {
          _type: RecordType.TODO,
          id: t.id,
          user_id: t.user_id,
          create_time: t.create_time,
          update_time: t.update_time,
          is_dirty: t.is_dirty,
          is_deleted: t.is_deleted,
          content: t.content,
          is_completed: t.is_completed,
          deadline: t.deadline
        };
      });

      const allData = [...list1, ...list2, ...list3].sort((a, b) => b.create_time - a.create_time);

      this.flowData = allData;
    } catch (err) {
      const error = err as BusinessError;
      console.error('Load data failed:', error.message);
    } finally {
      this.isLoading = false;
    }
  }

  // === 🎨 子组件：日记卡片 ===
  @Builder DiaryCard(item: FlowItemWithType) {
    Column() {
      Row() {
        Text(this.getMoodEmoji(item.mood || '')).fontSize(20)
        Blank()
        Text(this.getWeatherIcon(item.weather)).fontSize(16).fontColor(Color.Gray)
      }.width('100%').margin({ bottom: 8 })

      Text(item.content || '')
        .fontSize(15)
        .fontColor('#333333')
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .lineHeight(22)

      Text(this.formatTime(item.create_time))
        .fontSize(12)
        .fontColor('#999999')
        .margin({ top: 12 })
        .width('100%')
        .textAlign(TextAlign.End)
    }
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 8, color: '#1A000000', offsetY: 4 })
    .width('100%')
  }

  // === 💰 子组件：账单卡片 ===
  @Builder BillCard(item: FlowItemWithType) {
    Column() {
      Row() {
        Stack() {
          Circle({ width: 32, height: 32 }).fill(COLOR_BILL_BG)
          Text((item.type || '其').substring(0, 1)).fontSize(14).fontColor('#2E7D32')
        }

        Blank()
        Text(`-¥${(item.amount || 0).toFixed(1)}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }.width('100%').alignItems(VerticalAlign.Center)

      if (item.remark) {
        Text(item.remark)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ top: 10 })
      }

      Text(this.formatTime(item.create_time))
        .fontSize(11)
        .fontColor('#AAAAAA')
        .margin({ top: 8 })
        .width('100%')
        .textAlign(TextAlign.End)
    }
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 8, color: '#1A000000', offsetY: 4 })
    .width('100%')
  }

  // === ✅ 子组件：待办卡片 ===
  @Builder TodoCard(item: FlowItemWithType) {
    Row() {
      Checkbox({ name: 'completed', group: 'todo' })
        .select(item.is_completed === 1)
        .selectedColor('#2196F3')
        .width(20)
        .height(20)
        .margin({ right: 10 })
        .onChange((val) => {
          // TODO: 更新状态
        })

      Column() {
        Text(item.content || '')
          .fontSize(15)
          .decoration({ type: item.is_completed ? TextDecorationType.LineThrough : TextDecorationType.None, color: Color.Gray })
          .fontColor(item.is_completed ? Color.Gray : '#333333')

        if (item.deadline) {
          Text(`截止: ${this.formatDate(item.deadline)}`)
            .fontSize(11)
            .fontColor('#FF9800')
            .margin({ top: 4 })
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
    }
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 8, color: '#1A000000', offsetY: 4 })
    .width('100%')
  }

  // === 工具函数 ===
  getMoodEmoji(mood: string): string {
    const map: Record<string, string> = { 'happy': '😊', 'sad': '😢', 'calm': '🌿', 'angry': '😡' };
    return map[mood] || '😐';
  }

  getWeatherIcon(weather?: string): string {
    if (!weather) return '';
    const map: Record<string, string> = { 'sunny': '☀️', 'rainy': '🌧️', 'cloudy': '☁️' };
    return map[weather] || '';
  }

  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    return `${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
  }

  formatDate(timestamp: number): string {
    const date = new Date(timestamp);
    return `${date.getMonth() + 1}/${date.getDate()}`;
  }

  build() {
    Column() {
      // 1. 顶部栏
      Row() {
        Text('TimeFlow')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')

        Blank()

        Stack() {
          if (this.currentToken) {
            Text('☁️').fontSize(24)
          } else {
            Text('👤').fontSize(24)
              .onClick(() => {
                this.getUIContext().getRouter().pushUrl({ url: 'pages/LoginPage' })
              })
          }
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10, bottom: 10 })
      .backgroundColor('#F5F7FA')

      // 2. 瀑布流内容区
      WaterFlow() {
        ForEach(this.flowData, (item: FlowItemWithType) => {
          FlowItem() {
            if (item._type === RecordType.DIARY) {
              this.DiaryCard(item)
            } else if (item._type === RecordType.BILL) {
              this.BillCard(item)
            } else if (item._type === RecordType.TODO) {
              this.TodoCard(item)
            }
          }
          .width('100%')
        }, (item: FlowItemWithType) => item.id)
      }
      .columnsTemplate("1fr 1fr")
      .columnsGap(10)
      .rowsGap(10)
      .padding(10)
      .layoutWeight(1)
      .backgroundColor('#F5F7FA')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }
}