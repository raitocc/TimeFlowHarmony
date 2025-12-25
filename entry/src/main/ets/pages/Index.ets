import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel, RecordType } from '../common/model/Schema';
import { BusinessError } from '@kit.BasicServicesKit';
import { relationalStore } from '@kit.ArkData'; // 引入 Rdb 模块
import { HomeHeader, BottomControls } from '../view/HomeWidgets';
import { SyncService } from '../common/utils/SyncService';
import common from '@ohos.app.ability.common';
import { router } from '@kit.ArkUI'; // ✅ 引入 router

// 引入拆分出的组件和模型
import { TimelineView } from '../view/TimelineView';
import { DayGroup, FlowItemWithType } from '../common/model/Models';
// ✅ 引入 WidgetHelper
import { WidgetHelper } from '../common/utils/WidgetHelper';
import { notificationManager } from '@kit.NotificationKit';

@Entry
@Component
struct Index {
  @StorageLink('token') currentToken: string = '';
  // 原始全量数据 (缓存)
  @State allData: FlowItemWithType[] = [];
  // UI 渲染用的分组数据 (传递给 TimelineView)
  @State groupedData: DayGroup[] = [];
  @State currentFilter: string = 'all';
  @State isLoading: boolean = true;
  @State listRefreshKey: number = 0;

  async onPageShow() {
    // 1. 加载数据
    await this.loadData();

    // 2. 🔥 核心：检查是否有来自卡片的跳转指令
    // 每次显示页面时都检查一下，如果有指令就跳转
    this.checkWidgetNavigation();

    setTimeout(() => {
      this.requestNotificationPermission();
    }, 500);
  }

  // ✨ 申请权限逻辑
  async requestNotificationPermission() {
    try {
      const isEnabled = await notificationManager.isNotificationEnabled();
      if (!isEnabled) {
        // 只有未开启时才弹窗
        const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
        await notificationManager.requestEnableNotification(context);
      }
    } catch (err) {
      console.error(`[Index] Request notification failed: ${(err as BusinessError).message}`);
    }
  }

  // 🚀 处理卡片跳转
  checkWidgetNavigation() {
    // 读取 EntryAbility 存入的指令
    const targetPage = AppStorage.get<string>('widgetJumpTo');
    const targetTab = AppStorage.get<number>('widgetJumpTab');

    // 只有当目标是 AddPage 时才执行
    if (targetPage === 'pages/AddPage') {
      console.info(`[Index] Detecting widget jump request -> Tab ${targetTab}`);

      // ⚠️ 关键：消费掉这个指令 (置空)，防止下次从详情页返回 Index 时又自动跳回去
      AppStorage.setOrCreate('widgetJumpTo', '');

      // 执行跳转，使用 pushUrl 保留 Index 在栈底
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/AddPage',
        params: {
          initialTab: targetTab // 把 Tab 索引传给 AddPage
        }
      });
    }
  }

  // === 数据逻辑核心 ===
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

      // 转换逻辑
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

      const merged = [...list1, ...list2, ...list3].sort((a, b) => b.create_time - a.create_time);
      this.allData = merged;

      this.applyFilterAndGroup();
      this.listRefreshKey++;

    } catch (err) {
      console.error('Load failed:', (err as BusinessError).message);
    } finally {
      this.isLoading = false;
    }
  }

  // 🔄 新增：处理 Todo 打勾逻辑
  async toggleTodo(item: FlowItemWithType) {
    if (item._type !== RecordType.TODO) {
      return;
    }

    // 1. 计算新状态
    const newStatus = item.is_completed === 1 ? 0 : 1;
    const now = Date.now();

    try {
      // 2. 更新数据库
      // 注意：这里假设 DBManager.update 封装了 update 逻辑，或者我们需要手动构建 predicates
      const predicates = new relationalStore.RdbPredicates('local_todo');
      predicates.equalTo('id', item.id);

      const valueBucket: relationalStore.ValuesBucket = {
        is_completed: newStatus,
        update_time: now,
        is_dirty: 1 // 标记为脏数据，等待同步
      };

      await DBManager.update(valueBucket, predicates);

      // 🚀 核心：通知桌面卡片刷新数据！
      // 待办数变了，卡片必须更新
      WidgetHelper.refreshAllCards(this.getUIContext().getHostContext() as common.Context);

      // 3. 更新内存数据 (Optimistic Update)
      // 直接修改内存中的对象，避免重新 loadData 带来的闪烁，提升体验
      item.is_completed = newStatus;
      item.update_time = now;
      item.is_dirty = 1;

      // 4. 强制刷新 UI
      this.listRefreshKey++;

      console.info(`Todo ${item.id} toggled to ${newStatus}`);

    } catch (err) {
      console.error('Toggle todo failed:', (err as BusinessError).message);
    }
  }

  applyFilterAndGroup() {
    let filtered = this.allData;
    if (this.currentFilter !== 'all') {
      filtered = this.allData.filter(item => item._type === this.currentFilter);
    }
    this.groupData(filtered);
  }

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

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#F8F9FC')

      Column() {
        // 1. 顶部 Header
        HomeHeader({
          currentToken: this.currentToken,
          currentFilter: $currentFilter,
          onFilterClick: (filter: string) => {
            this.currentFilter = filter;
            this.applyFilterAndGroup();
          }
        })

        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color('#673AB7')
          }.width('100%').height('100%').justifyContent(FlexAlign.Center)
        } else {
          // 2. 时间轴列表视图
          TimelineView({
            groupedData: $groupedData,
            currentFilter: this.currentFilter,
            listRefreshKey: this.listRefreshKey,
            // 传递回调函数
            onTodoToggle: (item: FlowItemWithType) => {
              this.toggleTodo(item);
            }
          })
            .layoutWeight(1)
        }
      }
      .width('100%')
      .height('100%')

      // 3. 底部按钮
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