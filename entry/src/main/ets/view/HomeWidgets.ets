import { RecordType } from '../common/model/Schema';

// === 顶部栏 ===
@Component
export struct HomeHeader {
  @Prop currentToken: string;
  @Link currentFilter: string; // 双向绑定，确保父组件能收到变化

  // 提供一个回调，因为 @Link 有时候在复杂嵌套中触发 Watch 可能有延迟
  onFilterClick: (filter: string) => void = () => {};
  onSyncClick: () => void = () => {};

  build() {
    Column() {
      // 1. 顶部 Header (时间/电池栏忽略，因为这是App不是OS)
      Row() {
        // 标题 (TimeFlow)
        Text('TimeFlow')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          // 渐变色模拟 (ArkTS 渐变只能用于通用属性，这里简化为紫色)
          .fontColor('#673AB7')

        Blank()

        // 同步按钮
        Button({ type: ButtonType.Circle }) {
          // 根据 token 状态显示不同图标
          if (this.currentToken) {
            Text('☁️').fontSize(18).fontColor('#673AB7')
          } else {
            Text('☁️').fontSize(18).fontColor('#9E9E9E')
          }
        }
        .backgroundColor(this.currentToken ? '#EDE7F6' : '#F5F5F5')
        .width(36)
        .height(36)
        .onClick(() => {
          this.onSyncClick();
        })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10, bottom: 10 })
      .backgroundColor('#F8F9FC') // 背景色匹配

      // 2. 筛选 Chip 组
      List({ space: 8 }) {
        ListItem() { this.FilterChip('全部', 'all') }
        ListItem() { this.FilterChip('📝 日记', RecordType.DIARY) }
        ListItem() { this.FilterChip('💰 账单', RecordType.BILL) }
        ListItem() { this.FilterChip('✅ 待办', RecordType.TODO) }
      }
      .listDirection(Axis.Horizontal)
      .width('100%')
      .height(40)
      .scrollBar(BarState.Off)
      .padding({ left: 20, right: 20 })
      .alignListItem(ListItemAlign.Center)
    }
    .backgroundColor('#F8F9FC')
  }

  @Builder FilterChip(label: string, type: string) {
    Button(label)
      .type(ButtonType.Capsule)
      .backgroundColor(this.currentFilter === type ? '#1F2937' : '#FFFFFF') // Black vs White
      .fontColor(this.currentFilter === type ? '#FFFFFF' : '#6B7280') // White vs Gray-500
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .height(28)
      .border({ width: 1, color: this.currentFilter === type ? '#1F2937' : 'transparent' })
      .shadow(this.currentFilter === type ? { radius: 4, color: '#4D000000', offsetY: 2 } : { radius: 0, color: Color.Transparent })
      .onClick(() => {
        this.currentFilter = type; // 更新 Link
        this.onFilterClick(type);  // 触发回调
      })
  }
}

// === 底部 FAB ===
@Component
export struct BottomControls {
  onAddClick: () => void = () => {};
  onCalendarClick: () => void = () => {};

  build() {
    Row() {
      // 左侧日历
      Button() {
        Text('📅').fontSize(20)
      }
      .type(ButtonType.Circle)
      .width(44)
      .height(44)
      .backgroundColor('rgba(255, 255, 255, 0.8)')
      .backdropBlur(20) // 毛玻璃
      .shadow({ radius: 8, color: '#1A000000', offsetY: 4 })
      .border({ width: 1, color: 'rgba(255, 255, 255, 0.6)' })
      .onClick(this.onCalendarClick)

      Blank()

      // 右侧 FAB
      Button() {
        Text('➕').fontSize(24).fontColor(Color.White)
      }
      .type(ButtonType.Circle)
      .width(56) // 大一点
      .height(56)
      .backgroundColor('#1F2937') // Black
      .shadow({ radius: 8, color: '#4D000000', offsetY: 4 })
      .onClick(this.onAddClick)
    }
    .width('100%')
    .padding({ left: 24, right: 24, bottom: 32 })
    .hitTestBehavior(HitTestMode.Transparent)
  }
}