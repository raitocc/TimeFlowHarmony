import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel } from '../common/model/Schema';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { WidgetHelper } from '../common/utils/WidgetHelper';
import common from '@ohos.app.ability.common';
import { ReminderHelper } from '../common/utils/ReminderHelpre';

// 引入拆分后的组件
import { DiaryForm } from '../view/add/DiaryForm';
import { BillForm } from '../view/add/BillForm';
import { TodoForm } from '../view/add/TodoForm';

@Entry
@Component
struct AddPage {
  @State currentTab: number = 0;
  @State isLoading: boolean = false;

  // === 状态数据 ===
  // 日记状态
  @State diaryTime: Date = new Date();
  @State diaryContent: string = '';
  @State diaryMood: string = 'happy';
  @State diaryWeather: string = 'sunny';

  // 账单状态
  @State billTime: Date = new Date();
  @State billAmount: string = '';
  @State billType: string = '餐饮';
  @State billRemark: string = '';

  // 待办状态
  @State todoTime: Date = new Date();
  @State todoContent: string = '';
  @State todoDeadline: Date = new Date();
  @State hasDeadline: boolean = false;

  aboutToAppear() {
    const params = router.getParams() as Record<string, number>;
    if (params && params['initialTab'] !== undefined) {
      this.currentTab = params['initialTab'];
    }
  }

  onPageShow() {
    this.checkWidgetJump();
  }

  checkWidgetJump() {
    const targetPage = AppStorage.get<string>('widgetJumpTo');
    const targetTab = AppStorage.get<number>('widgetJumpTab');

    if (targetPage === 'pages/AddPage' && targetTab !== undefined) {
      console.info(`[AddPage] Detecting widget jump request -> Tab ${targetTab}`);
      this.currentTab = targetTab;
      AppStorage.setOrCreate('widgetJumpTo', '');
    }
  }

  // === 保存逻辑 ===
  async handleSave() {
    this.isLoading = true;
    try {
      const now = Date.now();
      const userId = 'guest';

      if (this.currentTab === 0) {
        if (!this.diaryContent.trim()) {
          this.getUIContext().getPromptAction().showToast({ message: '写点什么吧...' });
          return;
        }
        const diary: DiaryModel = {
          id: util.generateRandomUUID(true),
          user_id: userId,
          content: this.diaryContent,
          mood: this.diaryMood,
          weather: this.diaryWeather,
          create_time: this.diaryTime.getTime(),
          update_time: now,
          is_dirty: 1,
          is_deleted: 0,
          images: ''
        };
        await DBManager.insertOrUpdate('local_diary', diary);
      } else if (this.currentTab === 1) {
        const amount = parseFloat(this.billAmount);
        if (isNaN(amount) || amount <= 0) {
          this.getUIContext().getPromptAction().showToast({ message: '请输入有效金额' });
          return;
        }
        const bill: BillModel = {
          id: util.generateRandomUUID(true),
          user_id: userId,
          amount: amount,
          type: this.billType,
          remark: this.billRemark,
          create_time: this.billTime.getTime(),
          update_time: now,
          is_dirty: 1,
          is_deleted: 0
        };
        await DBManager.insertOrUpdate('local_bill', bill);
      } else if (this.currentTab === 2) {
        if (!this.todoContent.trim()) {
          this.getUIContext().getPromptAction().showToast({ message: '任务内容不能为空' });
          return;
        }

        let reminderId: number | undefined = undefined;
        if (this.hasDeadline) {
          reminderId = await ReminderHelper.publishReminder(this.todoContent, this.todoDeadline.getTime());
        }

        const todo: TodoModel = {
          id: util.generateRandomUUID(true),
          user_id: userId,
          content: this.todoContent,
          is_completed: 0,
          deadline: this.hasDeadline ? this.todoDeadline.getTime() : undefined,
          reminder_id: reminderId,
          create_time: this.todoTime.getTime(),
          update_time: now,
          is_dirty: 1,
          is_deleted: 0
        };
        await DBManager.insertOrUpdate('local_todo', todo);
      }

      WidgetHelper.refreshAllCards(this.getUIContext().getHostContext() as common.Context);
      this.getUIContext().getPromptAction().showToast({ message: '保存成功 ✨' });
      router.back();
    } catch (err) {
      console.error('Save failed', (err as BusinessError).message);
      this.getUIContext().getPromptAction().showToast({ message: '保存失败' });
    } finally {
      this.isLoading = false;
    }
  }

  @Builder TabBar() {
    Row() {
      this.TabItem('📝 日记', 0)
      this.TabItem('💰 账单', 1)
      this.TabItem('✅ 待办', 2)
    }
    .width('100%')
    .height(50)
    .backgroundColor('#F8F9FC')
    .margin({ bottom: 10 })
  }

  @Builder TabItem(label: string, index: number) {
    Column() {
      Text(label)
        .fontSize(15)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTab === index ? '#673AB7' : '#9CA3AF')
        .animation({ duration: 300 })

      if (this.currentTab === index) {
        Row()
          .width(16)
          .height(3)
          .backgroundColor('#673AB7')
          .borderRadius(2)
          .margin({ top: 4 })
          .transition(TransitionEffect.OPACITY.animation({ duration: 300 }))
      }
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
        this.currentTab = index;
      });
    })
  }

  build() {
    Column() {
      // 顶部导航 (Title Bar)
      Row() {
        Button({ type: ButtonType.Normal }) {
          Text('‹')
            .fontSize(32)
            .fontColor('#374151')
            .fontWeight(FontWeight.Lighter)
            .offset({ y: -2 })
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => router.back())

        Blank()

        Text('新增记录')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#111827')

        Blank()

        Button('保存')
          .height(32)
          .backgroundColor('#673AB7')
          .fontColor(Color.White)
          .fontSize(14)
          .borderRadius(16)
          .onClick(() => this.handleSave())
          .enabled(!this.isLoading)
          .width(60)
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 8, bottom: 8 })
      .backgroundColor(Color.White)

      this.TabBar()

      Scroll() {
        Column() {
          if (this.currentTab === 0) {
            // 使用引用传递 ($)
            DiaryForm({
              time: $diaryTime,
              content: $diaryContent,
              mood: $diaryMood,
              weather: $diaryWeather
            })
          } else if (this.currentTab === 1) {
            BillForm({
              time: $billTime,
              amount: $billAmount,
              type: $billType,
              remark: $billRemark
            })
          } else if (this.currentTab === 2) {
            TodoForm({
              createTime: $todoTime,
              content: $todoContent,
              hasDeadline: $hasDeadline,
              deadline: $todoDeadline
            })
          }
        }
        .width('100%')
        .padding({ bottom: 50 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .backgroundColor('#F8F9FC')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}