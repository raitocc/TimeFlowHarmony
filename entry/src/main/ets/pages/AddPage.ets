import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel } from '../common/model/Schema';
import { MOOD_LIST, WEATHER_LIST, BILL_TYPES } from '../common/constants/AppConstants';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { WidgetHelper } from '../common/utils/WidgetHelper';
import common from '@ohos.app.ability.common';
import { ReminderHelper } from '../common/utils/ReminderHelpre';

// ✨ 自定义时间选择器 (UI 优化版)
@Component
struct DateTimePicker {
  @Prop title: string = '';
  @Link date: Date;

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
      Row({ space: 8 }) {
        Text('🕒').fontSize(14)
        Text(this.title).fontSize(14).fontColor('#6B7280')
      }

      Blank()

      Row() {
        Text(this.formatFullTime(this.date))
          .fontSize(14)
          .fontColor('#374151')
          .fontWeight(FontWeight.Medium)
          .margin({ right: 4 })
        Text('›').fontSize(18).fontColor('#9CA3AF').margin({ bottom: 2 })
      }
      .backgroundColor('#F3F4F6')
      .padding({ left: 12, right: 8, top: 6, bottom: 6 })
      .borderRadius(8)
      .onClick(() => {
        DatePickerDialog.show({
          start: new Date("2020-01-01"),
          end: new Date("2030-12-31"),
          selected: this.date,
          onAccept: (value: DatePickerResult) => {
            const year = value.year ?? new Date().getFullYear();
            const month = value.month ?? new Date().getMonth();
            const day = value.day ?? new Date().getDate();
            const tempDate = new Date(this.date.getTime());
            tempDate.setFullYear(year, month, day);

            TimePickerDialog.show({
              selected: tempDate,
              useMilitaryTime: true,
              onAccept: (timeValue: TimePickerResult) => {
                const hour = timeValue.hour ?? 0;
                const minute = timeValue.minute ?? 0;
                const finalDate = new Date(tempDate.getTime());
                finalDate.setHours(hour, minute);
                this.date = finalDate;
              }
            })
          }
        })
      })
    }
    .width('100%')
    .height(48)
    .alignItems(VerticalAlign.Center)
  }
}

@Entry
@Component
struct AddPage {
  @State currentTab: number = 0;
  @State isLoading: boolean = false;

  @State diaryTime: Date = new Date();
  @State billTime: Date = new Date();

  // ✨ 新增：Todo 的创建时间 (恢复此功能)
  @State todoTime: Date = new Date();

  @State todoDeadline: Date = new Date();
  @State hasDeadline: boolean = false;

  @State diaryContent: string = '';
  @State diaryMood: string = 'happy';
  @State diaryWeather: string = 'sunny';

  @State billAmount: string = '';
  @State billType: string = '餐饮';
  @State billRemark: string = '';

  @State todoContent: string = '';

  // 🔥 核心逻辑 1：冷启动/路由跳转进入时接收参数
  aboutToAppear() {
    const params = router.getParams() as Record<string, number>;
    // 如果有 initialTab 参数 (比如从卡片跳过来)，就切换到对应 Tab
    if (params && params['initialTab'] !== undefined) {
      this.currentTab = params['initialTab'];
    }
  }

  // 🔥 核心逻辑 2：热启动/页面显示时检查全局指令
  onPageShow() {
    this.checkWidgetJump();
  }

  checkWidgetJump() {
    // 检查 AppStorage 里有没有 Widget 传来的指令
    const targetPage = AppStorage.get<string>('widgetJumpTo');
    const targetTab = AppStorage.get<number>('widgetJumpTab');

    // 如果指令是跳到 AddPage，并且我就在 AddPage，那直接切 Tab 就行
    if (targetPage === 'pages/AddPage' && targetTab !== undefined) {
      console.info(`[AddPage] Detecting widget jump request (Hot Start) -> Tab ${targetTab}`);

      // 1. 直接切换 Tab，无需跳转
      this.currentTab = targetTab;

      // 2. 消费掉这个指令 (置空)，防止下次返回 Index 时 Index 又跳一次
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

        // 🔔 1. 如果设置了截止时间，注册系统提醒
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
          reminder_id: reminderId, // ✨ 保存提醒ID
          create_time: this.todoTime.getTime(),
          update_time: now,
          is_dirty: 1,
          is_deleted: 0
        };
        await DBManager.insertOrUpdate('local_todo', todo);
      }

      // 🚀 核心：通知桌面卡片刷新数据！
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

  // === 1. 日记表单 (恢复沉浸式样式) ===
  @Builder DiaryForm() {
    Column({ space: 16 }) {
      // 顶部工具栏：时间、心情、天气
      Column({ space: 12 }) {
        DateTimePicker({ title: '记录时间', date: $diaryTime })

        Divider().color('#F3F4F6')

        // ✨ 优化：拆分为两行，分别使用 Scroll 列表，彻底解决挤压问题
        Column({ space: 12 }) {
          // 1. 心情选择栏
          Row() {
            Text('心情').fontSize(14).fontColor('#6B7280').width(40)
            List({ space: 8 }) {
              ForEach(MOOD_LIST, (item: Record<string, string>) => {
                ListItem() {
                  Text(item.emoji as string)
                    .fontSize(22)
                    .padding(6)
                    .backgroundColor(this.diaryMood === item.key ? '#FFF9C4' : 'transparent')
                    .borderRadius(8)
                    .scale({ x: this.diaryMood === item.key ? 1.2 : 1, y: this.diaryMood === item.key ? 1.2 : 1 })
                    .animation({ duration: 200 })
                    .onClick(() => this.diaryMood = item.key as string)
                }
              })
            }
            .listDirection(Axis.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
          }
          .width('100%')

          Divider().color('#F3F4F6')

          // 2. 天气选择栏
          Row() {
            Text('天气').fontSize(14).fontColor('#6B7280').width(40)
            List({ space: 4 }) {
              ForEach(WEATHER_LIST, (item: Record<string, string>) => {
                ListItem() {
                  Text(item.emoji as string)
                    .fontSize(18)
                    .padding(6)
                    .backgroundColor(this.diaryWeather === item.key ? '#E0F2FE' : 'transparent')
                    .borderRadius(8)
                    .opacity(this.diaryWeather === item.key ? 1 : 0.5)
                    .onClick(() => this.diaryWeather = item.key as string)
                }
              })
            }
            .listDirection(Axis.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
          }
          .width('100%')
        }
        .width('100%')
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 大文本框 (信纸风格)
      TextArea({ placeholder: '今天发生了什么...', text: this.diaryContent })
        .height(360)
        .fontSize(16)
        .lineHeight(24)
        .backgroundColor('#FEFBF6')
        .borderRadius(16)
        .padding(16)
        .onChange((val) => this.diaryContent = val)
    }
    .padding(20)
  }

  // === 2. 账单表单 (恢复大字号样式) ===
  @Builder BillForm() {
    Column({ space: 24 }) {
      DateTimePicker({ title: '入账时间', date: $billTime })

      // 金额输入 (居中大字)
      Column() {
        Text('支出金额').fontSize(14).fontColor('#9CA3AF').margin({ bottom: 8 })
        Row() {
          Text('¥').fontSize(26).fontWeight(FontWeight.Bold).fontColor('#1F2937').margin({ top: 4 })
          TextInput({ placeholder: '0.00', text: this.billAmount })
            .type(InputType.NUMBER_DECIMAL)
            .fontSize(34)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2937')
            .caretColor('#673AB7')
            .backgroundColor(Color.Transparent)
            .width('70%')
            .textAlign(TextAlign.Center)
            .inputFilter('^\\d*\\.?\\d{0,2}$', (val) => {
              // 这里可以弹窗提示 "最多两位小数"，也可以什么都不做（静默拦截）
            })
            .onChange((val) => this.billAmount = val)
        }
        .justifyContent(FlexAlign.Center)
        .padding({ bottom: 10 })
        .border({ width: { bottom: 1 }, color: '#E5E7EB' })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      // 类型选择 (Grid 布局优化)
      Column({ space: 12 }) {
        Text('消费类型').fontSize(14).fontColor('#6B7280')
        Grid() {
          ForEach(BILL_TYPES, (type: string) => {
            GridItem() {
              Text(type)
                .fontSize(13)
                .fontColor(this.billType === type ? '#FFFFFF' : '#4B5563')
                .backgroundColor(this.billType === type ? '#673AB7' : '#F3F4F6') // 选中紫色
                .width('100%')
                .height(40)
                .textAlign(TextAlign.Center)
                .borderRadius(10)
                .fontWeight(this.billType === type ? FontWeight.Medium : FontWeight.Normal)
                .onClick(() => this.billType = type)
                .animation({ duration: 200 })
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr 1fr')
        .rowsGap(12)
        .columnsGap(12)
        // ✨ 优化：增加高度，足以容纳 3 行 (4x3=12个)，解决溢出滚动问题
        .height(160)
      }

      // 备注
      TextInput({ placeholder: '📝 添加备注 (选填)', text: this.billRemark })
        .backgroundColor('#F9FAFB')
        .height(50)
        .borderRadius(12)
        .fontSize(14)
        .onChange((val) => this.billRemark = val)
    }
    .padding(20)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin(16)
    .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })
  }

  // === 3. 待办表单 (恢复卡片式样式) ===
  @Builder TodoForm() {
    Column({ space: 16 }) {
      // ✨ 新增：创建时间选择器 (此功能回归)
      Column() {
        DateTimePicker({ title: '创建时间', date: $todoTime })
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 输入框卡片
      Column() {
        TextArea({ placeholder: '准备做什么？', text: this.todoContent })
          .height(100)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .backgroundColor(Color.Transparent)
          .onChange((val) => this.todoContent = val)
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

      // 截止时间卡片
      Column() {
        Row() {
          Row({ space: 8 }) {
            Text('⏰').fontSize(18)
            Column() {
              Text('设置截止时间').fontSize(16).fontColor('#1F2937')
              Text('开启后将在到期时提醒').fontSize(12).fontColor('#9CA3AF')
            }.alignItems(HorizontalAlign.Start)
          }

          Blank()

          Toggle({ type: ToggleType.Switch, isOn: this.hasDeadline })
            .selectedColor('#673AB7')
            .onChange((isOn) => {
              animateTo({ duration: 200 }, () => {
                this.hasDeadline = isOn
              })
            })
        }
        .width('100%')
        .padding(4)

        if (this.hasDeadline) {
          Divider().color('#F3F4F6').margin({ top: 12, bottom: 12 })
          DateTimePicker({ title: '选择时间', date: $todoDeadline })
        }
      }
      .padding(16)
      .backgroundColor(Color.White)
      .borderRadius(16)
      .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })
    }
    .padding(20)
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
        // 左侧：返回箭头 (与右侧保存按钮平衡)
        Button({ type: ButtonType.Normal }) {
          Text('‹') // 使用更优雅的箭头符号
            .fontSize(32)
            .fontColor('#374151')
            .fontWeight(FontWeight.Lighter)
            .offset({ y: -2 }) // 微调视觉垂直居中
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

        // 右侧：保存按钮
        Button('保存')
          .height(32)
          .backgroundColor('#673AB7')
          .fontColor(Color.White)
          .fontSize(14)
          .borderRadius(16) // 胶囊型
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
      .backgroundColor('#F8F9FC') // 统一背景色
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}