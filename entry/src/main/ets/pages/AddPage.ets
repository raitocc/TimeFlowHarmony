import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel } from '../common/model/Schema';
import { MOOD_LIST, WEATHER_LIST, BILL_TYPES } from '../common/constants/AppConstants';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct AddPage {
  // 当前选中的 Tab: 0=日记, 1=账单, 2=待办
  @State currentTab: number = 0;
  @State isLoading: boolean = false;

  // === 通用数据 ===
  // 🕒 发生时间 (默认为当前，日记和账单共用)
  // 解释：补录昨天的日记时，修改这个时间，瀑布流就会显示在昨天
  @State selectedTime: Date = new Date();

  // === 表单数据绑定 ===
  // 1. 日记
  @State diaryContent: string = '';
  @State diaryMood: string = 'happy';
  @State diaryWeather: string = 'sunny';

  // 2. 账单
  @State billAmount: string = '';
  @State billType: string = '餐饮';
  @State billRemark: string = '';

  // 3. 待办
  @State todoContent: string = '';
  // 待办有自己的截止时间逻辑，不用通用的 selectedTime
  @State todoDeadline: Date = new Date();
  @State hasDeadline: boolean = false;

  // === 保存逻辑 ===
  async handleSave() {
    this.isLoading = true;
    try {
      const now = Date.now(); // 系统物理时间 (用于 update_time)
      // 业务时间 (用于 create_time): 待办按创建时刻算，日记/账单按用户选的时间算
      const happenTime = this.selectedTime.getTime();

      const userId = 'guest';

      if (this.currentTab === 0) {
        // 保存日记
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
          create_time: happenTime, // 🔥 使用用户选的时间
          update_time: now,
          is_dirty: 1,
          is_deleted: 0,
          images: ''
        };
        await DBManager.insertOrUpdate('local_diary', diary);

      } else if (this.currentTab === 1) {
        // 保存账单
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
          create_time: happenTime, // 🔥 使用用户选的时间
          update_time: now,
          is_dirty: 1,
          is_deleted: 0
        };
        await DBManager.insertOrUpdate('local_bill', bill);

      } else if (this.currentTab === 2) {
        // 保存待办
        if (!this.todoContent.trim()) {
          this.getUIContext().getPromptAction().showToast({ message: '任务内容不能为空' });
          return;
        }
        const todo: TodoModel = {
          id: util.generateRandomUUID(true),
          user_id: userId,
          content: this.todoContent,
          is_completed: 0,
          deadline: this.hasDeadline ? this.todoDeadline.getTime() : undefined,
          // 待办的创建时间通常就是现在，不用补录，所以用 now 没问题
          // 如果你也想让待办支持补录，这里也可以改成 happenTime
          create_time: now,
          update_time: now,
          is_dirty: 1,
          is_deleted: 0
        };
        await DBManager.insertOrUpdate('local_todo', todo);
      }

      this.getUIContext().getPromptAction().showToast({ message: '保存成功 ✨' });
      router.back();

    } catch (err) {
      console.error('Save failed', (err as BusinessError).message);
      this.getUIContext().getPromptAction().showToast({ message: '保存失败' });
    } finally {
      this.isLoading = false;
    }
  }

  // === 工具组件：日期时间选择器 ===
  // 封装了 "先选日期，再选时间" 的逻辑
  @Builder DateTimePicker(title: string, dateObj: Date, onDateUpdate: (d: Date) => void) {
    Row() {
      Text(title).fontSize(14).fontColor('#6B7280')

      Blank()

      Row() {
        Text(this.formatFullTime(dateObj))
          .fontSize(14)
          .fontColor('#374151')
          .margin({ right: 4 })
        Text('›').fontSize(18).fontColor('#9CA3AF').margin({ bottom: 2 })
      }
      .backgroundColor('#F3F4F6')
      .padding({ left: 12, right: 8, top: 6, bottom: 6 })
      .borderRadius(8)
      .onClick(() => {
        // 1. 弹出日期选择
        DatePickerDialog.show({
          start: new Date("2020-01-01"),
          end: new Date("2030-12-31"),
          selected: dateObj,
          onAccept: (value: DatePickerResult) => {
            // value.year, value.month(0-11), value.day
            const newDate = new Date(dateObj);
            newDate.setFullYear(value.year, value.month, value.day);

            // 2. 弹出时间选择
            TimePickerDialog.show({
              selected: dateObj,
              useMilitaryTime: true, // 24小时制
              onAccept: (timeValue: TimePickerResult) => {
                newDate.setHours(timeValue.hour, timeValue.minute);
                // 回调更新
                onDateUpdate(newDate);
              }
            })
          }
        })
      })
    }
    .width('100%')
    .height(40)
    .alignItems(VerticalAlign.Center)
  }

  // === 表单内容 ===

  // 1. 日记表单
  @Builder DiaryForm() {
    Column({ space: 16 }) {
      // 🕒 时间选择 (支持补录)
      this.DateTimePicker('发生时间', this.selectedTime, (d) => this.selectedTime = d)

      // 心情选择
      Text('今天心情怎么样？').fontSize(14).fontColor('#6B7280')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(MOOD_LIST, (item: Record<string, string>) => {
          Column() {
            Text(item.emoji as string).fontSize(28)
            Text(item.label as string).fontSize(10).fontColor('#9CA3AF')
          }
          .padding(8)
          .borderRadius(12)
          .backgroundColor(this.diaryMood === item.key ? '#FFF9C4' : '#F3F4F6')
          .border({ width: 2, color: this.diaryMood === item.key ? '#FCD34D' : 'transparent' })
          .onClick(() => this.diaryMood = item.key as string)
        })
      }

      // 文本输入
      TextArea({ placeholder: '记录当下的想法...', text: this.diaryContent })
        .height(180)
        .backgroundColor('#F9FAFB')
        .borderRadius(12)
        .onChange((val) => this.diaryContent = val)

      // 天气选择
      Row() {
        Text('天气: ').fontSize(14).fontColor('#6B7280')
        Blank()
        ForEach(WEATHER_LIST, (item: Record<string, string>) => {
          Text(item.emoji as string)
            .fontSize(20)
            .padding(8)
            .borderRadius(8)
            .backgroundColor(this.diaryWeather === item.key ? '#E0F2FE' : 'transparent')
            .onClick(() => this.diaryWeather = item.key as string)
        })
      }.width('100%').alignItems(VerticalAlign.Center)
    }
    .padding(20)
  }

  // 2. 账单表单
  @Builder BillForm() {
    Column({ space: 20 }) {
      // 🕒 时间选择 (支持补录)
      this.DateTimePicker('入账时间', this.selectedTime, (d) => this.selectedTime = d)

      // 金额输入
      Column() {
        Text('支出金额').fontSize(12).fontColor('#6B7280')
        Row() {
          Text('¥').fontSize(30).fontWeight(FontWeight.Bold).fontColor('#1F2937')
          TextInput({ placeholder: '0.00', text: this.billAmount })
            .type(InputType.Number)
            .fontSize(36)
            .fontWeight(FontWeight.Bold)
            .backgroundColor(Color.Transparent)
            .width('80%')
            .onChange((val) => this.billAmount = val)
        }
        .border({ width: { bottom: 1 }, color: '#E5E7EB' })
        .padding({ bottom: 10 })
      }

      // 分类选择
      Text('消费类型').fontSize(14).fontColor('#6B7280')
      Grid() {
        ForEach(BILL_TYPES, (type: string) => {
          GridItem() {
            Text(type)
              .fontSize(14)
              .fontColor(this.billType === type ? '#FFFFFF' : '#374151')
              .backgroundColor(this.billType === type ? '#10B981' : '#F3F4F6')
              .padding({ top: 8, bottom: 8, left: 16, right: 16 })
              .borderRadius(20)
              .onClick(() => this.billType = type)
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .rowsGap(10)
      .columnsGap(10)
      .height(120)

      // 备注
      TextInput({ placeholder: '备注 (选填)', text: this.billRemark })
        .backgroundColor('#F9FAFB')
        .height(50)
        .borderRadius(12)
        .onChange((val) => this.billRemark = val)
    }
    .padding(20)
  }

  // 3. 待办表单
  @Builder TodoForm() {
    Column({ space: 20 }) {
      // 内容
      TextInput({ placeholder: '准备做什么？', text: this.todoContent })
        .height(60)
        .fontSize(18)
        .backgroundColor('#F9FAFB')
        .borderRadius(12)
        .onChange((val) => this.todoContent = val)

      // 截止时间开关
      Row() {
        Column() {
          Text('截止时间').fontSize(16).fontColor('#1F2937')
          Text('开启后将在到期时提醒').fontSize(12).fontColor('#9CA3AF')
        }.alignItems(HorizontalAlign.Start)

        Blank()

        Toggle({ type: ToggleType.Switch, isOn: this.hasDeadline })
          .selectedColor('#673AB7')
          .onChange((isOn) => this.hasDeadline = isOn)
      }.width('100%')

      // 🔥 优化：截止时间选择器 (精确到分)
      if (this.hasDeadline) {
        // 复用 DateTimePicker
        this.DateTimePicker('选择截止时间', this.todoDeadline, (d) => this.todoDeadline = d)
      }
    }
    .padding(20)
  }

  // 辅助函数
  formatFullTime(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d} ${h}:${min}`;
  }

  // TabBar UI ... (保持不变)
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
        .fontSize(16)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTab === index ? '#673AB7' : '#9CA3AF')
        .animation({ duration: 300 })

      if (this.currentTab === index) {
        Row()
          .width(20)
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
      // 1. 顶部导航
      Row() {
        Button({ type: ButtonType.Circle }) {
          Text('✕').fontSize(18).fontColor('#6B7280')
        }
        .width(32).height(32).backgroundColor('#F3F4F6')
        .onClick(() => router.back())

        Blank()
        Text('新增记录').fontSize(18).fontWeight(FontWeight.Bold)
        Blank()

        Button('保存')
          .height(32)
          .backgroundColor('#673AB7')
          .fontSize(14)
          .onClick(() => this.handleSave())
          .enabled(!this.isLoading)
      }
      .width('100%')
      .padding(16)

      // 2. Tab 栏
      this.TabBar()

      // 3. 表单内容区
      Scroll() {
        Column() {
          if (this.currentTab === 0) {
            this.DiaryForm()
          } else if (this.currentTab === 1) {
            this.BillForm()
          } else if (this.currentTab === 2) {
            this.TodoForm()
          }
        }
        .width('100%')
        // 增加底部留白，防止按钮太贴底
        .padding({ bottom: 50 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}