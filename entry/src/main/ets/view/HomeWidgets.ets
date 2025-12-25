import { RecordType } from '../common/model/Schema';
import { SyncService } from '../common/utils/SyncService';
import { UserStore } from '../common/utils/UserStore';

// === 顶部栏 ===
@Component
export struct HomeHeader {
  @Prop currentToken: string;
  @Link currentFilter: string;

  onFilterClick: (filter: string) => void = () => {};

  // 📝 改动1：这里必须定义为返回 Promise，因为父组件传进来的逻辑是异步的
  onSyncClick: () => Promise<void> = async () => {};

  async handleLogout() {
    await UserStore.setToken('');
  }

  async handleUserClick() {
    const uiContext = this.getUIContext();

    if (!this.currentToken) {
      uiContext.getRouter().pushUrl({ url: 'pages/LoginPage' });
    } else {
      ActionSheet.show({
        title: '数据同步与账户',
        message: '请选择操作',
        autoCancel: true,
        alignment: DialogAlignment.Bottom,
        sheets: [
          {
            title: '☁️ 立即同步数据',
            action: async () => {
              // 📝 改动2：这里加上 await，确保同步逻辑执行完
              await this.onSyncClick();
            }
          },
          {
            title: '🚪 退出登录',
            action: () => {
              this.handleLogout();
            }
          }
        ]
      })
    }
  }

  build() {
    Column() {
      Row() {
        Text('TimeFlow')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#673AB7')

        Blank()

        Button({ type: ButtonType.Circle }) {
          if (this.currentToken) {
            Text('☁️').fontSize(18).fontColor('#673AB7')
          } else {
            Text('👤').fontSize(18).fontColor('#9E9E9E')
          }
        }
        .backgroundColor(this.currentToken ? '#EDE7F6' : '#F5F5F5')
        .width(36)
        .height(36)
        .onClick(() => {
          this.handleUserClick();
        })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10, bottom: 10 })
      .backgroundColor('#F8F9FC')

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

  @Builder
  FilterChip(label: string, type: string) {
    Button(label)
      .type(ButtonType.Capsule)
      .backgroundColor(this.currentFilter === type ? '#1F2937' : '#FFFFFF')
      .fontColor(this.currentFilter === type ? '#FFFFFF' : '#6B7280')
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .height(28)
      .border({ width: 1, color: this.currentFilter === type ? '#1F2937' : 'transparent' })
      .shadow(this.currentFilter === type ? { radius: 4, color: '#4D000000', offsetY: 2 } : { radius: 0, color: Color.Transparent })
      .onClick(() => {
        this.currentFilter = type;
        this.onFilterClick(type);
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
      Button() {
        Text('📅').fontSize(20)
      }
      .type(ButtonType.Circle)
      .width(44)
      .height(44)
      .backgroundColor('rgba(255, 255, 255, 0.8)')
      .backdropBlur(20)
      .shadow({ radius: 8, color: '#1A000000', offsetY: 4 })
      .border({ width: 1, color: 'rgba(255, 255, 255, 0.6)' })
      .onClick(this.onCalendarClick)

      Blank()

      Button() {
        Text('➕').fontSize(24).fontColor(Color.White)
      }
      .type(ButtonType.Circle)
      .width(56)
      .height(56)
      .backgroundColor('#1F2937')
      .shadow({ radius: 8, color: '#4D000000', offsetY: 4 })
      .onClick(this.onAddClick)
    }
    .width('100%')
    .padding({ left: 24, right: 24, bottom: 32 })
    .hitTestBehavior(HitTestMode.Transparent)
  }
}