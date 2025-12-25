import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel, RecordType, BaseRecord } from '../common/model/Schema';
import { BusinessError } from '@kit.BasicServicesKit';
import { HomeHeader, BottomControls } from '../view/HomeWidgets';
import { DiaryCard, BillCard, TodoCard, CardProps } from '../view/RecordCards';
import { SyncService } from '../common/utils/SyncService';

// 扩展类型定义
interface FlowItemWithType extends CardProps {
  _type: string;
}

// 分组结构
interface DayGroup {
  dateStr: string; // YYYY-MM-DD
  displayDate: string; // "今天"
  leftItems: FlowItemWithType[]; // 偶数项
  rightItems: FlowItemWithType[]; // 奇数项
}

@Entry
@Component
struct Index {
  @StorageLink('token') currentToken: string = '';
  // 原始全量数据 (缓存)
  @State allData: FlowItemWithType[] = [];
  // UI 渲染用的分组数据
  @State groupedData: DayGroup[] = [];
  @State currentFilter: string = 'all';
  @State isLoading: boolean = true;
  // 🔥 强制刷新 Key
  @State listRefreshKey: number = 0;

  async onPageShow() {
    // 页面显示时（包括从子页面返回），重新加载数据
    await this.loadData();
  }

  // 加载数据
  async loadData() {
    this.isLoading = true;
    try {
      const p1 = DBManager.queryAll<DiaryModel>('local_diary');
      const p2 = DBManager.queryAll<BillModel>('local_bill');
      const p3 = DBManager.queryAll<TodoModel>('local_todo');

      const GeneratedDestructArray_1 = await Promise.all([p1, p2, p3]);
      const diaries = GeneratedDestructArray_1[0];
      const bills = GeneratedDestructArray_1[1];
      const todos = GeneratedDestructArray_1[2];

      // 转换并打标签
      const list1 = diaries.map((d): FlowItemWithType => ({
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
      } as FlowItemWithType));

      const list2 = bills.map((b): FlowItemWithType => ({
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
      } as FlowItemWithType));

      const list3 = todos.map((t): FlowItemWithType => ({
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
      } as FlowItemWithType));

      // 合并 & 排序
      const merged = [...list1, ...list2, ...list3].sort((a, b) => b.create_time - a.create_time);
      this.allData = merged;

      // 初始分组
      this.applyFilterAndGroup();

      // 🔥 强制刷新信号
      this.listRefreshKey++;

    } catch (err) {
      console.error('Load failed:', (err as BusinessError).message);
    } finally {
      this.isLoading = false;
    }
  }

  // 筛选并分组
  applyFilterAndGroup() {
    let filtered = this.allData;
    if (this.currentFilter !== 'all') {
      filtered = this.allData.filter(item => item._type === this.currentFilter);
    }
    this.groupData(filtered);
  }

  // 分组核心逻辑
  groupData(list: FlowItemWithType[]) {
    const map = new Map<string, FlowItemWithType[]>();

    list.forEach(item => {
      const d = new Date(item.create_time);
      const key = `${d.getFullYear()}-${(d.getMonth() + 1).toString().padStart(2, '0')}-${d.getDate()
        .toString()
        .padStart(2, '0')}`;
      if (!map.has(key)) {
        map.set(key, []);
      }
      map.get(key)?.push(item);
    });

    const groups: DayGroup[] = [];
    const sortedKeys = Array.from(map.keys()).sort((a, b) => new Date(b).getTime() - new Date(a).getTime());

    sortedKeys.forEach(key => {
      const items = map.get(key) || [];
      const left: FlowItemWithType[] = [];
      const right: FlowItemWithType[] = [];
      items.forEach((item, index) => {
        if (index % 2 === 0) {
          left.push(item);
        } else {
          right.push(item);
        }
      });

      groups.push({
        dateStr: key,
        displayDate: this.formatDisplayDate(key),
        leftItems: left,
        rightItems: right
      });
    });

    this.groupedData = groups;
  }

  formatDisplayDate(dateStr: string): string {
    const target = new Date(dateStr);
    const now = new Date();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const targetDay = new Date(target.getFullYear(), target.getMonth(), target.getDate());
    const diff = today.getTime() - targetDay.getTime();

    if (diff === 0) {
      return '今天';
    }
    if (diff === 86400000) {
      return '昨天';
    }
    return dateStr;
  }

  // 渲染单个卡片
  @Builder
  RenderCard(item: FlowItemWithType) {
    Column() {
      if (item._type === RecordType.DIARY) {
        DiaryCard({ item: item })
      } else if (item._type === RecordType.BILL) {
        BillCard({ item: item })
      } else if (item._type === RecordType.TODO) {
        TodoCard({ item: item })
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

  // 组 Header
  @Builder
  GroupHeader(group: DayGroup) {
    Row() {
      // 1. 点
      Stack() {
        Circle({ width: 14, height: 14 }).fill('#F8F9FC')
        Circle({ width: 10, height: 10 })
          .fill(Color.White)
          .stroke('#818CF8')
          .strokeWidth(3)
      }
      .width(14).height(14)

      // 2. 日期胶囊
      Text(group.displayDate)
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor('#9CA3AF')
        .backgroundColor('rgba(255,255,255,0.6)')
        .backdropBlur(10)
        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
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
    Stack({ alignContent: Alignment.Bottom }) {
      // 0. 页面背景
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#F8F9FC')

      // 1. 主内容区
      Column() {
        // 顶部 Header
        HomeHeader({
          currentToken: this.currentToken,
          currentFilter: $currentFilter,
          onFilterClick: (filter: string) => {
            this.currentFilter = filter;
            this.applyFilterAndGroup();
          },
          // 📝 改动：处理同步逻辑并刷新 UI
          onSyncClick: async () => {
            // 1. 执行同步
            const success = await SyncService.syncFull(this.getUIContext());

            // 2. 如果成功，重新拉取本地数据库的数据并刷新 UI
            if (success) {
              await this.loadData();
            }
          }
        })

        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color('#673AB7')
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
        } else {
          Stack({ alignContent: Alignment.TopStart }) {
            // 背景线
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
                ListItemGroup({ header: this.GroupHeader(group) }) {
                  ListItem() {
                    Row() {
                      // 左栏
                      Column() {
                        ForEach(group.leftItems, (item: FlowItemWithType) => {
                          this.RenderCard(item)
                        }, (item: FlowItemWithType) => item.id)
                      }
                      .layoutWeight(1)
                      .padding({ right: 4 })

                      // 右栏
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
                    .padding({ left: 50, right: 16, bottom: 20 })
                  }
                }
              }, (group: DayGroup) => {
                return group.dateStr + '_' + this.currentFilter + '_' + this.listRefreshKey;
              })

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
            .sticky(StickyStyle.Header)
            .zIndex(1)
          }
          .layoutWeight(1)
        }
      }
      .width('100%')
      .height('100%')

      // 2. 底部按钮
      BottomControls({
        onCalendarClick: () => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/CalendarPage' });
        },
        onAddClick: () => {
          this.getUIContext().getRouter().pushUrl({ url: 'pages/AddPage' });
        }
      })
    }
  }
}