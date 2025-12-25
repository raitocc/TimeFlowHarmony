import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel, RecordType } from '../common/model/Schema';
import { MOOD_LIST } from '../common/constants/AppConstants';

// --- 类型定义 ---

interface CalendarDay {
  dateObj: Date;
  dayNum: number;
  isCurrentMonth: boolean;
  isToday: boolean;
  hasDiary: boolean;
  hasBill: boolean;
  hasTodo: boolean;
  mood: string | null;
  expense: number;
}

// 选中日期的详情汇总
interface DailySummary {
  expense: number;
  mood: string | null;
  completedTodos: number;
  totalTodos: number;
  hasDiary: boolean;
}

@Entry
@Component
struct CalendarPage {
  @State currentYear: number = new Date().getFullYear();
  @State currentMonth: number = new Date().getMonth() + 1; // 1-12
  @State selectedDate: Date = new Date(); // 默认选中今天

  @State calendarDays: CalendarDay[] = [];
  @State selectedSummary: DailySummary | null = null;
  @State isLoading: boolean = false;

  // 原始数据缓存，用于切换月份时快速计算
  @State allDiaries: DiaryModel[] = [];
  @State allBills: BillModel[] = [];
  @State allTodos: TodoModel[] = [];

  async aboutToAppear() {
    await this.loadAllData();
    this.generateCalendar();
    this.updateSelectedSummary();
  }

  // 1. 加载所有数据 (为了简单，一次性拉取，实际可按月拉取)
  async loadAllData() {
    this.isLoading = true;
    const p1 = DBManager.queryAll<DiaryModel>('local_diary');
    const p2 = DBManager.queryAll<BillModel>('local_bill');
    const p3 = DBManager.queryAll<TodoModel>('local_todo');

    const GeneratedDestructArray_1 = await Promise.all([p1, p2, p3]);
    const d = GeneratedDestructArray_1[0];
    const b = GeneratedDestructArray_1[1];
    const t = GeneratedDestructArray_1[2];
    this.allDiaries = d;
    this.allBills = b;
    this.allTodos = t;
    this.isLoading = false;
  }

  // 2. 生成日历数据
  generateCalendar() {
    const days: CalendarDay[] = [];

    // 获取当月第一天和最后一天
    const firstDay = new Date(this.currentYear, this.currentMonth - 1, 1);
    const lastDay = new Date(this.currentYear, this.currentMonth, 0);

    const daysInMonth = lastDay.getDate();
    const startWeekDay = firstDay.getDay(); // 0 (周日) - 6 (周六)

    // 填充上个月的占位 (透明或灰色)
    for (let i = 0; i < startWeekDay; i++) {
      // 简单处理：这里放空对象或者上个月日期，为了UI简单，我们放空
      // 为了 Grid 布局对齐，必须占位
      const prevDate = new Date(this.currentYear, this.currentMonth - 1, - (startWeekDay - 1 - i));
      days.push(this.buildDayModel(prevDate, false));
    }

    // 填充当月
    for (let i = 1; i <= daysInMonth; i++) {
      const date = new Date(this.currentYear, this.currentMonth - 1, i);
      days.push(this.buildDayModel(date, true));
    }

    this.calendarDays = days;
  }

  // 构建单日数据模型
  buildDayModel(date: Date, isCurrentMonth: boolean): CalendarDay {
    const now = new Date();
    const isToday = isCurrentMonth &&
      date.getDate() === now.getDate() &&
      date.getMonth() === now.getMonth() &&
      date.getFullYear() === now.getFullYear();

    // 筛选当日数据
    // 注意：这里简单比对年月日，实际应处理时区
    const isSameDay = (ts: number) => {
      const d = new Date(ts);
      return d.getFullYear() === date.getFullYear() &&
        d.getMonth() === date.getMonth() &&
        d.getDate() === date.getDate();
    };

    const diaries = this.allDiaries.filter((d): boolean => isSameDay(d.create_time));
    const bills = this.allBills.filter((b): boolean => isSameDay(b.create_time));
    const todos = this.allTodos.filter(t => t.deadline ? isSameDay(t.deadline) : isSameDay(t.create_time)); // 待办按DDL或创建时间算

    // 计算汇总信息
    let totalExpense = 0;
    bills.forEach(b => totalExpense += (b.amount || 0));

    // 取当天的最后一个心情
    const mood = diaries.length > 0 ? diaries[0].mood : null;

    return {
      dateObj: date,
      dayNum: date.getDate(),
      isCurrentMonth: isCurrentMonth,
      isToday: isToday,
      hasDiary: diaries.length > 0,
      hasBill: bills.length > 0,
      hasTodo: todos.length > 0,
      mood: mood,
      expense: totalExpense
    };
  }

  // 3. 更新选中日期的概览
  updateSelectedSummary() {
    const date = this.selectedDate;
    const isSameDay = (ts: number) => {
      const d = new Date(ts);
      return d.getFullYear() === date.getFullYear() &&
        d.getMonth() === date.getMonth() &&
        d.getDate() === date.getDate();
    };

    const diaries = this.allDiaries.filter((d): boolean => isSameDay(d.create_time));
    const bills = this.allBills.filter((b): boolean => isSameDay(b.create_time));
    const todos = this.allTodos.filter(t => t.deadline ? isSameDay(t.deadline) : isSameDay(t.create_time));

    let expense = 0;
    bills.forEach(b => expense += (b.amount || 0));

    let completed = 0;
    todos.forEach(t => { if (t.is_completed) completed++; });

    this.selectedSummary = {
      expense: expense,
      mood: diaries.length > 0 ? diaries[0].mood : null,
      completedTodos: completed,
      totalTodos: todos.length,
      hasDiary: diaries.length > 0
    };
  }

  // === 交互逻辑 ===

  prevMonth() {
    if (this.currentMonth === 1) {
      this.currentMonth = 12;
      this.currentYear--;
    } else {
      this.currentMonth--;
    }
    this.generateCalendar();
  }

  nextMonth() {
    if (this.currentMonth === 12) {
      this.currentMonth = 1;
      this.currentYear++;
    } else {
      this.currentMonth++;
    }
    this.generateCalendar();
  }

  onDayClick(day: CalendarDay) {
    this.selectedDate = day.dateObj;
    // 如果点击的是上个月/下个月的灰色日期，自动切换月份
    if (!day.isCurrentMonth) {
      if (day.dayNum > 20) this.prevMonth(); // 简单判断：大号数字肯定是上个月
      else this.nextMonth();
    }
    this.updateSelectedSummary();
  }

  // === UI ===

  @Builder MonthHeader() {
    Row() {
      Button({ type: ButtonType.Circle }) {
        Text('‹').fontSize(24).fontColor('#6B7280')
      }
      .width(36).height(36).backgroundColor(Color.Transparent)
      .onClick(() => this.prevMonth())

      Text(`${this.currentYear}年 ${this.currentMonth}月`)
        .fontSize(18).fontWeight(FontWeight.Bold).fontColor('#1F2937')

      Button({ type: ButtonType.Circle }) {
        Text('›').fontSize(24).fontColor('#6B7280')
      }
      .width(36).height(36).backgroundColor(Color.Transparent)
      .onClick(() => this.nextMonth())
    }
    .width('100%').justifyContent(FlexAlign.SpaceBetween).padding({ left: 16, right: 16, top: 16, bottom: 8 })
  }

  @Builder WeekHeader() {
    Row() {
      ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string, index: number) => {
        Text(day)
          .fontSize(12)
          .fontColor(index === 0 || index === 6 ? '#F97316' : '#9CA3AF') // 周末橙色
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
      })
    }
    .width('100%').padding({ bottom: 8 })
  }

  @Builder SummaryCard() {
    if (this.selectedSummary) {
      Column({ space: 12 }) {
        // 标题
        Row() {
          Text(`${this.selectedDate.getMonth() + 1}月${this.selectedDate.getDate()}日 概览`)
            .fontSize(14).fontWeight(FontWeight.Bold).fontColor('#6B7280')
          Blank()
          Text('TimeFlow Summary').fontSize(10).fontColor('#D1D5DB')
        }.width('100%')

        // 1. 消费卡片
        if (this.selectedSummary.expense > 0) {
          Row() {
            Row({ space: 12 }) {
              // ✅ 使用 Stack 包裹 Circle 和 Text
              Stack() {
                Circle({ width: 36, height: 36 }).fill('#FFF7ED')
                Text('💰').fontSize(16)
              }

              Column() {
                Text('当日支出').fontSize(10).fontColor('#6B7280')
                Text(`¥ ${this.selectedSummary.expense.toFixed(2)}`).fontSize(16).fontWeight(FontWeight.Bold)
              }.alignItems(HorizontalAlign.Start)
            }
            Blank()
            Text('查看明细').fontSize(10).fontColor('#FB923C').backgroundColor('#FFF7ED').padding(6).borderRadius(8)
          }
          .width('100%').padding(12).backgroundColor(Color.White).borderRadius(16)
          .shadow({ radius: 4, color: '#0D000000', offsetY: 2 })
        }

        // 2. 待办与心情
        Row({ space: 10 }) {
          // 待办
          if (this.selectedSummary.totalTodos > 0) {
            Column() {
              Row({ space: 4 }) {
                Text('✅').fontSize(14)
                Text('待办完成').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#16A34A')
              }
              Text(`已完成 ${this.selectedSummary.completedTodos}/${this.selectedSummary.totalTodos} 项`).fontSize(10).fontColor('#4B5563').margin({ top: 4 })
              // 进度条
              Row() {
                Rect().width(`${(this.selectedSummary.completedTodos / this.selectedSummary.totalTodos) * 100}%`).height(4).fill('#22C55E').borderRadius(2)
              }.width('100%').height(4).backgroundColor('#F3F4F6').borderRadius(2).margin({ top: 6 }).clip(true)
            }
            .layoutWeight(1).padding(12).backgroundColor(Color.White).borderRadius(16)
            .shadow({ radius: 4, color: '#0D000000', offsetY: 2 })
          }

          // 心情
          if (this.selectedSummary.hasDiary) {
            Column() {
              Row({ space: 4 }) {
                Text('😊').fontSize(14)
                Text('当日心情').fontSize(12).fontWeight(FontWeight.Bold).fontColor('#2563EB')
              }
              Row({ space: 8 }) {
                Text(this.getMoodEmoji(this.selectedSummary.mood || '')).fontSize(24)
                Text(this.getMoodLabel(this.selectedSummary.mood || '')).fontSize(12).fontColor('#6B7280')
              }.margin({ top: 8 })
            }
            .layoutWeight(1).padding(12).backgroundColor(Color.White).borderRadius(16)
            .shadow({ radius: 4, color: '#0D000000', offsetY: 2 })
          }
        }
      }
      .padding(16)
      .margin({ top: 10 })
    }
  }

  getMoodEmoji(mood: string): string {
    const map: Record<string, string> = { 'happy': '😆', 'sad': '😔', 'calm': '🌿', 'angry': '😠', 'excited': '🤩' };
    return map[mood] || '😐';
  }

  getMoodLabel(mood: string): string {
    const map: Record<string, string> = { 'happy': '开心', 'sad': '低落', 'calm': '平静', 'angry': '生气', 'excited': '超兴奋' };
    return map[mood] || '平淡';
  }

  build() {
    // ✅ 修复：使用 Stack 分离背景和内容
    Stack() {
      // 1. 底层：模糊的背景图
      // 这样模糊只会应用在图片上，不会影响上层的文字
      Image($r('app.media.app_icon'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .blur(80) // 大光圈模糊，制造极光氛围
        .opacity(0.5) // 降低透明度，让背景不抢戏

      // 2. 中间层：半透明蒙层（提升文字可读性）
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(243, 244, 246, 0.7)') // #F3F4F6 的半透明版

      // 3. 顶层：清晰的内容
      Column() {
        // 顶部导航
        Row() {
          Button({ type: ButtonType.Circle }) {
            Text('←').fontSize(18)
          }
          .width(32).height(32).backgroundColor('#F3F4F6')
          .onClick(() => router.back())

          Text('时光日历').fontSize(18).fontWeight(FontWeight.Bold).margin({ left: 16 })

          Blank()
        }
        .width('100%').padding(16)

        Scroll() {
          Column() {
            // 日历卡片容器
            Column() {
              this.MonthHeader()
              this.WeekHeader()

              // 日历网格
              Grid() {
                ForEach(this.calendarDays, (day: CalendarDay) => {
                  GridItem() {
                    Column() {
                      // 日期数字
                      Text(day.dayNum.toString())
                        .fontSize(14)
                        .fontWeight(day.isToday || this.isSameDate(day.dateObj, this.selectedDate) ? FontWeight.Bold : FontWeight.Normal)
                        .fontColor(this.getDateColor(day))

                      // 底部小圆点
                      Row({ space: 2 }) {
                        if (day.hasTodo) Circle({ width: 4, height: 4 }).fill('#4ADE80') // Green
                        if (day.hasBill) Circle({ width: 4, height: 4 }).fill('#FB923C') // Orange
                        if (day.hasDiary) Circle({ width: 4, height: 4 }).fill('#60A5FA') // Blue
                      }
                      .margin({ top: 4 })
                      .height(4) // 占位
                    }
                    .width(40).height(40)
                    .justifyContent(FlexAlign.Center)
                    .borderRadius(20)
                    .backgroundColor(this.isSameDate(day.dateObj, this.selectedDate) ? '#1F2937' : 'transparent') // 选中变黑
                    .onClick(() => this.onDayClick(day))
                  }
                })
              }
              .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
              .rowsGap(8)
              .height(300) // 固定高度防止抖动
            }
            .backgroundColor('rgba(255,255,255,0.7)')
            .backdropBlur(20) // 这个模糊是“背景模糊”（毛玻璃），它只会模糊卡片背后的东西，不会模糊卡片里面的字，用在这里是对的！✅
            .borderRadius(24)
            .margin({ left: 16, right: 16 })
            .padding(8)
            .shadow({ radius: 8, color: '#0D000000', offsetY: 4 })

            // 详情概览
            this.SummaryCard()
          }
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%').height('100%')
    }
    .width('100%').height('100%')
    .backgroundColor('#F3F4F6')
  }

  // 辅助函数：比较日期
  isSameDate(d1: Date, d2: Date): boolean {
    return d1.getFullYear() === d2.getFullYear() &&
      d1.getMonth() === d2.getMonth() &&
      d1.getDate() === d2.getDate();
  }

  getDateColor(day: CalendarDay): string {
    if (this.isSameDate(day.dateObj, this.selectedDate)) return '#FFFFFF'; // 选中变白
    if (day.isToday) return '#2563EB'; // 今天蓝色
    if (!day.isCurrentMonth) return '#D1D5DB'; // 非本月灰色
    return '#374151'; // 普通黑色
  }
}