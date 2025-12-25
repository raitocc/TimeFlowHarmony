import { RecordType } from '../common/model/Schema';
import { SyncService } from '../common/utils/SyncService';
import { UserStore } from '../common/utils/UserStore';

// === 顶部栏 ===
@Component
export struct HomeHeader {
  @Prop currentToken: string;
  @Link currentFilter: string; // 双向绑定，确保父组件能收到变化
  // 提供一个回调，因为 @Link 有时候在复杂嵌套中触发 Watch 可能有延迟
  onFilterClick: (filter: string) => void = () => {
  };
  onSyncClick: () => void = () => {
  };

  // 退出登录回调
  async handleLogout() {
    await UserStore.setToken('');
    // 强制刷新或通知父组件
  }

  // 点击头像/云朵的处理逻辑
  async handleUserClick() {
    const uiContext = this.getUIContext();

    if (!this.currentToken) {
      // 未登录 -> 跳登录页
      uiContext.getRouter().pushUrl({ url: 'pages/LoginPage' });
    } else {
      // 已登录 -> 弹菜单
      ActionSheet.show({
        title: '数据同步与账户',
        message: '请选择操作',
        autoCancel: true,
        alignment: DialogAlignment.Bottom,
        sheets: [
          {
            title: '☁️ 立即同步数据',
            action: async () => {
              await SyncService.syncFull(uiContext);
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
      // 1. 顶部 Header (时间/电池栏忽略，因为这是App不是OS)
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
            // 未登录显示人头
            Text('👤').fontSize(18).fontColor('#9E9E9E')
          }
        }
        .backgroundColor(this.currentToken ? '#EDE7F6' : '#F5F5F5')
        .width(36)
        .height(36)
        .onClick(() => {
          this.handleUserClick(); // 🔥 新的点击逻辑
        })
      }
      .width('100%')
      .padding({
        left: 20,
        right: 20,
        top: 10,
        bottom: 10
      })
      .backgroundColor('#F8F9FC')

      // 2. 筛选 Chip 组
      List({ space: 8 }) {
        ListItem() {
          this.FilterChip('全部', 'all')
        }

        ListItem() {
          this.FilterChip('📝 日记', RecordType.DIARY)
        }

        ListItem() {
          this.FilterChip('💰 账单', RecordType.BILL)
        }

        ListItem() {
          this.FilterChip('✅ 待办', RecordType.TODO)
        }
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
      .backgroundColor(this.currentFilter === type ? '#1F2937' : '#FFFFFF') // Black vs White
      .fontColor(this.currentFilter === type ? '#FFFFFF' : '#6B7280') // White vs Gray-500
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .height(28)
      .border({ width: 1, color: this.currentFilter === type ? '#1F2937' : 'transparent' })
      .shadow(this.currentFilter === type ? { radius: 4, color: '#4D000000', offsetY: 2 } :
        { radius: 0, color: Color.Transparent })
      .onClick(() => {
        this.currentFilter = type; // 更新 Link
        this.onFilterClick(type); // 触发回调
      })
  }
}

// === 底部 FAB ===
@Component
export struct BottomControls {
  onAddClick: () => void = () => {
  };
  onCalendarClick: () => void = () => {
  };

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