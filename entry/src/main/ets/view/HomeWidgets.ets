import { RecordType } from '../common/model/Schema';
import { UserStore } from '../common/utils/UserStore';

// === 顶部栏 ===
@Component
export struct HomeHeader {
  @Prop currentToken: string;
  @Link currentFilter: string;

  onFilterClick: (filter: string) => void = () => {};

  async handleUserClick() {
    const uiContext = this.getUIContext();

    if (!this.currentToken) {
      // 未登录 -> 去登录页
      uiContext.getRouter().pushUrl({ url: 'pages/LoginPage' });
    } else {
      // 已登录 -> 去个人中心 (UserPage)
      uiContext.getRouter().pushUrl({ url: 'pages/UserPage' });
    }
  }

  build() {
    Column() {
      // 1. 标题栏
      Row() {
        Text('TimeFlow')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#673AB7') // Deep Purple

        Blank()

        // 用户头像按钮
        Button({ type: ButtonType.Circle }) {
          if (this.currentToken) {
            // 已登录显示紫色云朵/头像
            Text('😊').fontSize(18) // 这里可以用图片代替
          } else {
            // 未登录显示灰色人像
            Text('👤').fontSize(18).fontColor('#9E9E9E')
          }
        }
        .backgroundColor(this.currentToken ? '#EDE7F6' : '#FFFFFF')
        .width(40)
        .height(40)
        .shadow({ radius: 8, color: '#0D000000', offsetY: 2 })
        .onClick(() => {
          this.handleUserClick();
        })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 12, bottom: 12 })
      .backgroundColor('#F8F9FC')

      // 2. 过滤器 Filter Chips
      List({ space: 10 }) {
        ListItem() { this.FilterChip('全部', 'all') }
        ListItem() { this.FilterChip('📝 日记', RecordType.DIARY) }
        ListItem() { this.FilterChip('💰 账单', RecordType.BILL) }
        ListItem() { this.FilterChip('✅ 待办', RecordType.TODO) }
      }
      .listDirection(Axis.Horizontal)
      .width('100%')
      .height(48)
      .scrollBar(BarState.Off)
      .padding({ left: 24, right: 24 })
      .alignListItem(ListItemAlign.Center)
    }
    .backgroundColor('#F8F9FC')
  }

  @Builder
  FilterChip(label: string, type: string) {
    Button(label)
      .type(ButtonType.Capsule)
      .backgroundColor(this.currentFilter === type ? '#673AB7' : '#FFFFFF')
      .fontColor(this.currentFilter === type ? '#FFFFFF' : '#6B7280')
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .height(32)
      .border({ width: 1, color: this.currentFilter === type ? '#673AB7' : 'transparent' })
      .shadow(this.currentFilter === type
        ? { radius: 8, color: 'rgba(103, 58, 183, 0.3)', offsetY: 3 }
        : { radius: 0, color: Color.Transparent })
      .onClick(() => {
        this.currentFilter = type;
        this.onFilterClick(type);
      })
      .animation({ duration: 300, curve: Curve.FastOutSlowIn })
  }
}

// === 底部 FAB ===
@Component
export struct BottomControls {
  onAddClick: () => void = () => {};
  onCalendarClick: () => void = () => {};

  build() {
    Row() {
      // 📅 左侧：日历入口
      Button() {
        Text('📅').fontSize(24)
      }
      .type(ButtonType.Circle)
      .width(56)
      .height(56)
      .backgroundColor('rgba(255, 255, 255, 0.9)')
      .backdropBlur(20)
      .shadow({ radius: 12, color: 'rgba(0, 0, 0, 0.08)', offsetY: 4 })
      .border({ width: 1, color: 'rgba(255, 255, 255, 0.8)' })
      .onClick(this.onCalendarClick)

      Blank()

      // ➕ 右侧：新增按钮
      Button() {
        Text('➕')
          .fontSize(32) // 图标稍微大一点
          .fontWeight(FontWeight.Lighter)
          .fontColor('#673AB7')
      }
      .type(ButtonType.Circle)
      .width(56)
      .height(56)
      .backgroundColor('rgba(255, 255, 255, 0.95)')
      .backdropBlur(20)
      .shadow({ radius: 12, color: 'rgba(103, 58, 183, 0.15)', offsetY: 4 })
      .border({ width: 1, color: 'rgba(255, 255, 255, 0.8)' })
      .onClick(this.onAddClick)
    }
    .width('100%')
    .padding({ left: 32, right: 32, bottom: 36 })
    .hitTestBehavior(HitTestMode.Transparent)
  }
}