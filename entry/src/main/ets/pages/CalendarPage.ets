import { router } from '@kit.ArkUI';
import { DBManager } from '../common/utils/DBManager';
import { DiaryModel, BillModel, TodoModel } from '../common/model/Schema';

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
  @State currentMonth: number = new Date().getMonth() + 1;
  @State selectedDate: Date = new Date();

  @State calendarDays: CalendarDay[] = [];
  @State selectedSummary: DailySummary | null = null;
  @State isLoading: boolean = false;

  @State allDiaries: DiaryModel[] = [];
  @State allBills: BillModel[] = [];
  @State allTodos: TodoModel[] = [];

  async aboutToAppear() {
    await this.loadAllData();
    this.generateCalendar();
    this.updateSelectedSummary();
  }

  async loadAllData() {
    this.isLoading = true;
    const p1 = DBManager.queryAll<DiaryModel>('local_diary');
    const p2 = DBManager.queryAll<BillModel>('local_bill');
    const p3 = DBManager.queryAll<TodoModel>('local_todo');

    const res = await Promise.all([p1, p2, p3]);
    this.allDiaries = res[0];
    this.allBills = res[1];
    this.allTodos = res[2];
    this.isLoading = false;
  }

  generateCalendar() {
    const days: CalendarDay[] = [];
    const firstDay = new Date(this.currentYear, this.currentMonth - 1, 1);
    const lastDay = new Date(this.currentYear, this.currentMonth, 0);
    const daysInMonth = lastDay.getDate();
    const startWeekDay = firstDay.getDay();

    for (let i = 0; i < startWeekDay; i++) {
      const prevDate = new Date(this.currentYear, this.currentMonth - 1, - (startWeekDay - 1 - i));
      days.push(this.buildDayModel(prevDate, false));
    }

    for (let i = 1; i <= daysInMonth; i++) {
      const date = new Date(this.currentYear, this.currentMonth - 1, i);
      days.push(this.buildDayModel(date, true));
    }
    this.calendarDays = days;
  }

  buildDayModel(date: Date, isCurrentMonth: boolean): CalendarDay {
    const now = new Date();
    const isToday = isCurrentMonth &&
      date.getDate() === now.getDate() &&
      date.getMonth() === now.getMonth() &&
      date.getFullYear() === now.getFullYear();

    const isSameDay = (ts: number) => {
      const d = new Date(ts);
      return d.getFullYear() === date.getFullYear() &&
        d.getMonth() === date.getMonth() &&
        d.getDate() === date.getDate();
    };

    const diaries = this.allDiaries.filter((d): boolean => isSameDay(d.create_time));
    const bills = this.allBills.filter((b): boolean => isSameDay(b.create_time));
    const todos = this.allTodos.filter(t => t.deadline ? isSameDay(t.deadline) : isSameDay(t.create_time));

    let totalExpense = 0;
    bills.forEach(b => totalExpense += (b.amount || 0));

    return {
      dateObj: date,
      dayNum: date.getDate(),
      isCurrentMonth: isCurrentMonth,
      isToday: isToday,
      hasDiary: diaries.length > 0,
      hasBill: bills.length > 0,
      hasTodo: todos.length > 0,
      mood: diaries.length > 0 ? diaries[0].mood : null,
      expense: totalExpense
    };
  }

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

    // 只要有数据就显示 Summary
    const hasData = diaries.length > 0 || bills.length > 0 || todos.length > 0;

    if (hasData) {
      this.selectedSummary = {
        expense: expense,
        mood: diaries.length > 0 ? diaries[0].mood : null,
        completedTodos: completed,
        totalTodos: todos.length,
        hasDiary: diaries.length > 0
      };
    } else {
      this.selectedSummary = null;
    }
  }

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
    if (!day.isCurrentMonth) {
      if (day.dayNum > 20) this.prevMonth();
      else this.nextMonth();
    }
    this.updateSelectedSummary();
  }

  getMoodEmoji(mood: string): string {
    const map: Record<string, string> = { 'happy': '😊', 'sad': '😔', 'calm': '🌿', 'angry': '😠', 'excited': '😆' };
    return map[mood] || '😐';
  }

  getMoodLabel(mood: string): string {
    const map: Record<string, string> = { 'happy': '开心', 'sad': '低落', 'calm': '平静', 'angry': '生气', 'excited': '超兴奋' };
    return map[mood] || '平淡';
  }

  isSameDate(d1: Date, d2: Date): boolean {
    return d1.getFullYear() === d2.getFullYear() &&
      d1.getMonth() === d2.getMonth() &&
      d1.getDate() === d2.getDate();
  }

  // === UI Builders ===

  @Builder MonthHeader() {
    Row() {
      Button({ type: ButtonType.Circle }) {
        Text('‹').fontSize(24).fontColor('#6B7280').offset({ y: -2 })
      }
      .width(36).height(36).backgroundColor(Color.Transparent)
      .onClick(() => this.prevMonth())

      Text(`${this.currentYear}年 ${this.currentMonth}月`)
        .fontSize(18).fontWeight(FontWeight.Bold).fontColor('#1F2937')

      Button({ type: ButtonType.Circle }) {
        Text('›').fontSize(24).fontColor('#6B7280').offset({ y: -2 })
      }
      .width(36).height(36).backgroundColor(Color.Transparent)
      .onClick(() => this.nextMonth())
    }
    .width('100%').justifyContent(FlexAlign.SpaceBetween).padding({ left: 8, right: 8, top: 8, bottom: 12 })
  }

  @Builder WeekHeader() {
    Row() {
      ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string, index: number) => {
        Text(day)
          .fontSize(12)
          .fontColor(index === 0 || index === 6 ? '#F97316' : '#9CA3AF')
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
      })
    }
    .width('100%').padding({ bottom: 12 })
  }

  @Builder SummaryCard() {
    if (this.selectedSummary) {
      Column({ space: 16 }) {
        // 标题
        Row() {
          Text(`${this.selectedDate.getMonth() + 1}月${this.selectedDate.getDate()}日 概览`)
            .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#374151')
          Blank()
          Text('Daily Summary').fontSize(12).fontColor('#D1D5DB')
        }.width('100%')

        // 1. 消费卡片
        if (this.selectedSummary.expense > 0) {
          Row() {
            Stack() {
              Circle({ width: 40, height: 40 }).fill('#FFF7ED')
              Text('💰').fontSize(20)
            }
            .margin({ right: 12 })

            Column() {
              Text('当日支出').fontSize(12).fontColor('#6B7280')
              Text(`¥ ${this.selectedSummary.expense.toFixed(2)}`)
                .fontSize(20).fontWeight(FontWeight.Bold).fontColor('#1F2937')
            }.alignItems(HorizontalAlign.Start)

            Blank()
          }
          .width('100%').padding(16).backgroundColor(Color.White).borderRadius(20)
          .shadow({ radius: 8, color: '#0A000000', offsetY: 4 })
        }

        // 2. 待办与心情 (双栏)
        Row({ space: 12 }) {
          // 待办
          if (this.selectedSummary.totalTodos > 0) {
            Column() {
              Row({ space: 6 }) {
                Text('✅').fontSize(16)
                Text('待办').fontSize(14).fontWeight(FontWeight.Bold).fontColor('#1F2937')
              }
              Blank()
              Text(`${this.selectedSummary.completedTodos}/${this.selectedSummary.totalTodos}`)
                .fontSize(24).fontWeight(FontWeight.Bold).fontColor('#1F2937')

              // 进度条
              Row() {
                Rect().width(`${(this.selectedSummary.completedTodos / this.selectedSummary.totalTodos) * 100}%`)
                  .height(6).fill('#10B981').borderRadius(3)
              }.width('100%').height(6).backgroundColor('#F3F4F6').borderRadius(3).margin({ top: 8 }).clip(true)
            }
            .layoutWeight(1).height(120).padding(16).backgroundColor(Color.White).borderRadius(20)
            .shadow({ radius: 8, color: '#0A000000', offsetY: 4 })
            .alignItems(HorizontalAlign.Start)
          }

          // 心情
          if (this.selectedSummary.hasDiary) {
            Column() {
              Row({ space: 6 }) {
                Text('😊').fontSize(16)
                Text('心情').fontSize(14).fontWeight(FontWeight.Bold).fontColor('#1F2937')
              }
              Blank()
              Text(this.getMoodEmoji(this.selectedSummary.mood || '')).fontSize(40)
              Text(this.getMoodLabel(this.selectedSummary.mood || ''))
                .fontSize(12).fontColor('#6B7280').margin({ top: 4 })
            }
            .layoutWeight(1).height(120).padding(16).backgroundColor(Color.White).borderRadius(20)
            .shadow({ radius: 8, color: '#0A000000', offsetY: 4 })
          }
        }
      }
      .width('100%')
    } else {
      // Empty State
      Column({ space: 16 }) {
        Text(`${this.selectedDate.getMonth() + 1}月${this.selectedDate.getDate()}日`)
          .fontSize(16).fontWeight(FontWeight.Bold).fontColor('#9CA3AF')

        Column() {
          Text('📭').fontSize(40).opacity(0.5)
          Text('这一天暂时没有记录').fontSize(14).fontColor('#9CA3AF').margin({ top: 8 })
        }
        .width('100%').height(160).justifyContent(FlexAlign.Center)
        .backgroundColor('rgba(255,255,255,0.5)').borderRadius(20)
        .border({ width: 1, color: 'rgba(255,255,255,0.8)', style: BorderStyle.Dashed })
      }
      .width('100%')
    }
  }

  build() {
    Stack() {
      // 1. 背景层
      Image($r('app.media.app_icon'))
        .width('100%').height('100%').objectFit(ImageFit.Cover)
        .blur(80).opacity(0.4)

      Column()
        .width('100%').height('100%')
        .backgroundColor('rgba(243, 244, 246, 0.75)')

      // 2. 内容层
      Column() {
        // 顶部导航
        Row() {
          Button({ type: ButtonType.Normal }) {
            Text('‹').fontSize(32).fontColor('#374151').fontWeight(FontWeight.Lighter).offset({ y: -2 })
          }
          .width(40).height(40).backgroundColor(Color.Transparent)
          .onClick(() => router.back())

          Text('时光日历').fontSize(18).fontWeight(FontWeight.Medium).fontColor('#1F2937')
          Blank()
          // View().width(40) // 占位保持居中
        }
        .width('100%').padding({ left: 12, right: 16, top: 8, bottom: 8 })

        // ✨✨✨ 核心修改：将日历固定在顶部，不随 Scroll 滚动 ✨✨✨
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
                    .fontWeight(this.isSameDate(day.dateObj, this.selectedDate) ? FontWeight.Bold : FontWeight.Medium)
                    .fontColor(this.isSameDate(day.dateObj, this.selectedDate) ? '#FFFFFF' : (day.isToday ? '#673AB7' : '#374151'))
                    .opacity(day.isCurrentMonth ? 1 : 0.3)

                  // 底部小圆点
                  Row({ space: 3 }) {
                    if (day.hasTodo) Circle({ width: 4, height: 4 }).fill(this.isSameDate(day.dateObj, this.selectedDate) ? '#FFFFFF' : '#4ADE80')
                    if (day.hasBill) Circle({ width: 4, height: 4 }).fill(this.isSameDate(day.dateObj, this.selectedDate) ? '#FFFFFF' : '#FB923C')
                    if (day.hasDiary) Circle({ width: 4, height: 4 }).fill(this.isSameDate(day.dateObj, this.selectedDate) ? '#FFFFFF' : '#60A5FA')
                  }
                  .margin({ top: 4 })
                  .height(4)
                }
                .width(40).height(40)
                .justifyContent(FlexAlign.Center)
                .borderRadius(20) // 圆形
                // 选中态背景色：深紫色
                .backgroundColor(this.isSameDate(day.dateObj, this.selectedDate) ? '#673AB7' : 'transparent')
                .onClick(() => this.onDayClick(day))
                .animation({ duration: 200 }) // 添加轻微点击动画
              }
            })
          }
          .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
          .rowsGap(2)
          .height(280) // 固定高度，确保结构稳定
        }
        .backgroundColor('rgba(255,255,255,0.7)')
        .backdropBlur(20)
        .borderRadius(24)
        .margin({ left: 16, right: 16, bottom: 16 }) // 底部留出间距
        .padding(12)
        .shadow({ radius: 12, color: 'rgba(103, 58, 183, 0.08)', offsetY: 6 }) // 紫色系淡淡投影

        // ✨✨✨ 滚动区域：只包含详情卡片 ✨✨✨
        Scroll() {
          Column() {
            this.SummaryCard()
          }
          .padding({ left: 20, right: 20, bottom: 40 })
          .width('100%')
        }
        .layoutWeight(1) // 占满剩余高度
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
    }
    .width('100%').height('100%')
    .backgroundColor('#F3F4F6')
  }
}