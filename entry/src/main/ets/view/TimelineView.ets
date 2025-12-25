import { DayGroup, FlowItemWithType } from '../common/model/Models';
import { RecordType } from '../common/model/Schema';
import { DiaryCard, BillCard, TodoCard } from './RecordCards';

@Component
export struct TimelineView {
  // 接收父组件处理好的分组数据
  @Link groupedData: DayGroup[];
  @Prop currentFilter: string;
  @Prop listRefreshKey: number;

  // 新增：父组件传递的回调函数
  onTodoToggle: (item: FlowItemWithType) => void = () => {};

  // 渲染单个卡片 (点击跳转逻辑封装在此)
  @Builder
  RenderCard(item: FlowItemWithType) {
    Column() {
      if (item._type === RecordType.DIARY) {
        DiaryCard({ item: item })
      } else if (item._type === RecordType.BILL) {
        BillCard({ item: item })
      } else if (item._type === RecordType.TODO) {
        TodoCard({
          item: item,
          // 传递点击回调
          onCheckClick: () => {
            if (this.onTodoToggle) {
              this.onTodoToggle(item);
            }
          }
        })
      }
    }
    .onClick(() => {
      // 路由分发
      let targetPage = '';
      if (item._type === RecordType.DIARY) {
        targetPage = 'pages/detail/DiaryDetailPage';
      }
      if (item._type === RecordType.BILL) {
        targetPage = 'pages/detail/BillDetailPage';
      }
      if (item._type === RecordType.TODO) {
        targetPage = 'pages/detail/TodoDetailPage';
      }

      if (targetPage) {
        this.getUIContext().getRouter().pushUrl({
          url: targetPage,
          params: { id: item.id }
        });
      }
    })
  }

  // 组 Header (时间线节点)
  @Builder
  GroupHeader(group: DayGroup) {
    Row() {
      // 1. 点
      Stack() {
        Circle({ width: 14, height: 14 }).fill('#F8F9FC')
        Circle({ width: 10, height: 10 })
          .fill(Color.White)
          .stroke('#818CF8') // Indigo-400
          .strokeWidth(3)
      }
      .width(14).height(14)

      // 2. 日期胶囊
      Text(group.displayDate)
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor('#9CA3AF') // Gray-400
        .backgroundColor('rgba(255,255,255,0.6)')
        .backdropBlur(10)
        .padding({
          left: 8,
          right: 8,
          top: 2,
          bottom: 2
        })
        .borderRadius(10)
        .shadow({ radius: 2, color: '#0D000000', offsetY: 1 })
        .margin({ left: 10 })
    }
    .width('100%')
    .height(44)
    .alignItems(VerticalAlign.Center)
    .padding({ left: 21 })
    .backgroundColor('#F8F9FC')
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 🔥 贯穿时间背景线
      Column()
        .width(2)
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [['#E5E7EB', 0.0], ['#E5E7EB', 0.8], ['transparent', 1.0]]
        })
        .margin({ left: 27 })
        .zIndex(0)

      // 核心列表
      List() {
        ForEach(this.groupedData, (group: DayGroup) => {
          // 吸顶 Header
          ListItemGroup({ header: this.GroupHeader(group) }) {
            ListItem() {
              // 双栏布局容器
              Row() {
                // 左栏 (偶数)
                Column() {
                  ForEach(group.leftItems, (item: FlowItemWithType) => {
                    this.RenderCard(item)
                  }, (item: FlowItemWithType) => item.id)
                }
                .layoutWeight(1)
                .padding({ right: 4 })

                // 右栏 (奇数)
                Column() {
                  ForEach(group.rightItems, (item: FlowItemWithType) => {
                    this.RenderCard(item)
                  }, (item: FlowItemWithType) => item.id)
                }
                .layoutWeight(1)
                .padding({ left: 4 })
              }
              .alignItems(VerticalAlign.Top)
              .width('100%')
              // 留出左边距给时间线
              .padding({ left: 50, right: 16, bottom: 20 })
            }
          }
        }, (group: DayGroup) => {
          // 强制刷新 Key
          return group.dateStr + '_' + this.currentFilter + '_' + this.listRefreshKey;
        })

        // 底部结束语
        ListItem() {
          Column() {
            Text('End of Timeline')
              .fontSize(10)
              .fontColor('#D1D5DB')
              .textCase(TextCase.UpperCase)
              .letterSpacing(2)
          }.width('100%').height(100).justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .sticky(StickyStyle.Header) // 吸顶
      .zIndex(1)
    }
    .layoutWeight(1)
  }
}