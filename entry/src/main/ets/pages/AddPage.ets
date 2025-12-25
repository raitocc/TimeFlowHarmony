import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel } from '../common/model/Schema';
import { MOOD_LIST, WEATHER_LIST, BILL_TYPES } from '../common/constants/AppConstants';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

// ✨✨✨ 关键变更：将 DateTimePicker 提取为独立的自定义组件 ✨✨✨
// 使用 @Component + @Link 是解决“数据变了UI不刷新”的终极方案
@Component
struct DateTimePicker {
  @Prop title: string = '';
  // 🔥 核心：使用 @Link 建立双向绑定
  // 这意味着组件内部修改 date，父组件会立即同步，且 UI 必定刷新
  @Link date: Date;

  // 格式化时间工具函数
  private formatFullTime(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d} ${h}:${min}`;
  }

  build() {
    Row() {
      Text(this.title).fontSize(14).fontColor('#6B7280')

      Blank()

      Row() {
        // 直接使用 this.date，由于是 @Link，这里的变化会被系统精准捕捉
        Text(this.formatFullTime(this.date))
          .fontSize(14)
          .fontColor('#374151')
          .margin({ right: 4 })
        Text('›').fontSize(18).fontColor('#9CA3AF').margin({ bottom: 2 })
      }
      .backgroundColor('#F3F4F6')
      .padding({ left: 12, right: 8, top: 6, bottom: 6 })
      .borderRadius(8)
      .onClick(() => {
        // 1. 📅 弹出日期选择
        DatePickerDialog.show({
          start: new Date("2020-01-01"),
          end: new Date("2030-12-31"),
          selected: this.date, // 使用当前 Link 的时间
          onAccept: (value: DatePickerResult) => {
            const year = value.year ?? new Date().getFullYear();
            const month = value.month ?? new Date().getMonth();
            const day = value.day ?? new Date().getDate();

            // 创建临时对象，保留原有时间
            const tempDate = new Date(this.date.getTime());
            tempDate.setFullYear(year, month, day);

            // 2. ⏰ 弹出时间选择
            TimePickerDialog.show({
              selected: tempDate, // 传入刚刚选好日期的对象
              useMilitaryTime: true,
              onAccept: (timeValue: TimePickerResult) => {
                const hour = timeValue.hour ?? 0;
                const minute = timeValue.minute ?? 0;

                // 创建最终的新对象
                const finalDate = new Date(tempDate.getTime());
                finalDate.setHours(hour, minute);

                console.info(`[Picker] Updating Link date to: ${finalDate.toString()}`);

                // 🔥🔥🔥 关键操作：直接赋值给 @Link 变量 🔥🔥🔥
                // 这不仅更新了父组件的数据，还强制触发当前组件的重绘
                this.date = finalDate;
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
}

@Entry
@Component
struct AddPage {
  // 当前选中的 Tab: 0=日记, 1=账单, 2=待办
  @State currentTab: number = 0;
  @State isLoading: boolean = false;

  // === 🕒 时间状态隔离 ===
  @State diaryTime: Date = new Date();
  @State billTime: Date = new Date();

  // 待办的截止时间
  @State todoDeadline: Date = new Date();
  @State hasDeadline: boolean = false;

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

  // === 保存逻辑 ===
  async handleSave() {
    this.isLoading = true;
    try {
      const now = Date.now();
      const userId = 'guest';

      if (this.currentTab === 0) {
        // --- 保存日记 ---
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
        // --- 保存账单 ---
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
        // --- 保存待办 ---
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

  // === 表单内容组件 ===

  // 1. 日记表单
  @Builder DiaryForm() {
    Column({ space: 16 }) {
      // ✅ 使用自定义组件，并用 $ 符号传递引用
      DateTimePicker({ title: '发生时间', date: $diaryTime })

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

      TextArea({ placeholder: '记录当下的想法...', text: this.diaryContent })
        .height(180)
        .backgroundColor('#F9FAFB')
        .borderRadius(12)
        .onChange((val) => this.diaryContent = val)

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
    .id('diary_form_container')
  }

  // 2. 账单表单
  @Builder BillForm() {
    Column({ space: 20 }) {
      // ✅ 使用自定义组件，并用 $ 符号传递引用
      DateTimePicker({ title: '入账时间', date: $billTime })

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

      TextInput({ placeholder: '备注 (选填)', text: this.billRemark })
        .backgroundColor('#F9FAFB')
        .height(50)
        .borderRadius(12)
        .onChange((val) => this.billRemark = val)
    }
    .padding(20)
    .id('bill_form_container')
  }

  // 3. 待办表单
  @Builder TodoForm() {
    Column({ space: 20 }) {
      TextInput({ placeholder: '准备做什么？', text: this.todoContent })
        .height(60)
        .fontSize(18)
        .backgroundColor('#F9FAFB')
        .borderRadius(12)
        .onChange((val) => this.todoContent = val)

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

      if (this.hasDeadline) {
        // ✅ 使用自定义组件，并用 $ 符号传递引用
        DateTimePicker({ title: '选择截止时间', date: $todoDeadline })
      }
    }
    .padding(20)
    .id('todo_form_container')
  }

  // TabBar UI (保持不变)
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
      // 顶部导航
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

      this.TabBar()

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