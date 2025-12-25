import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { TodoModel } from '../../common/model/Schema';
import { DateTimePicker } from '../../view/DateTimePicker';
import { ReminderHelper } from '../../common/utils/ReminderHelpre';

@Entry
@Component
struct TodoDetailPage {
  @State todo: TodoModel | null = null;
  @State isEditing: boolean = false;
  @State isLoading: boolean = true;

  // 编辑态数据
  @State editContent: string = '';
  @State editCreateTime: Date = new Date(); // 创建时间
  @State editDeadline: Date = new Date();   // 截止时间
  @State hasDeadline: boolean = false;      // 是否有截止时间

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params['id']) this.loadData(params['id']);
  }

  async loadData(id: string) {
    this.isLoading = true;
    const data = await DBManager.queryById<TodoModel>('local_todo', id);
    if (data) {
      this.todo = data;
      this.editContent = data.content;
      this.editCreateTime = new Date(data.create_time);
      if (data.deadline) {
        this.editDeadline = new Date(data.deadline);
        this.hasDeadline = true;
      } else {
        this.hasDeadline = false;
        this.editDeadline = new Date(); // 默认给个当前时间作为起点
      }
    }
    this.isLoading = false;
  }

  async handleSave() {
    if (!this.todo) return;

    if (!this.editContent.trim()) {
      this.getUIContext().getPromptAction().showToast({ message: '任务内容不能为空' });
      return;
    }

    let newReminderId: number | undefined = this.todo.reminder_id;

    // 如果原来有提醒，且现在关掉了 或者 时间变了 -> 先取消旧的
    if (this.todo.reminder_id) {
      if (!this.hasDeadline || this.editDeadline.getTime() !== this.todo.deadline) {
        await ReminderHelper.cancelReminder(this.todo.reminder_id);
        newReminderId = undefined;
      }
    }

    // 如果现在有截止时间，且 (原来没提醒 或 时间变了) -> 发个新的
    if (this.hasDeadline) {
      // 只有当时间变更了，或者原来没有ID时才重新发布，避免重复
      if (!this.todo.reminder_id || this.editDeadline.getTime() !== this.todo.deadline) {
        newReminderId = await ReminderHelper.publishReminder(this.editContent, this.editDeadline.getTime());
      }
    }

    const updated: TodoModel = {
      id: this.todo.id,
      user_id: this.todo.user_id,
      create_time: this.editCreateTime.getTime(), // 更新创建时间
      is_deleted: this.todo.is_deleted,
      is_completed: this.todo.is_completed, // 保持完成状态
      reminder_id: newReminderId,
      content: this.editContent,
      deadline: this.hasDeadline ? this.editDeadline.getTime() : undefined,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_todo', updated);
    this.todo = updated;
    this.isEditing = false;
    this.getUIContext().getPromptAction().showToast({ message: '保存成功 ✨' });
  }

  async handleDelete() {
    if (!this.todo) return;
    AlertDialog.show({
      title: '删除任务',
      message: '确定要删除这个待办事项吗？',
      autoCancel: true,
      alignment: DialogAlignment.Bottom,
      offset: { dx: 0, dy: -20 },
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认删除', fontColor: '#D32F2F',
        action: async () => {
          if (this.todo!.reminder_id) {
            await ReminderHelper.cancelReminder(this.todo!.reminder_id);
          }
          await DBManager.deleteLogical('local_todo', this.todo!.id);
          this.getUIContext().getPromptAction().showToast({ message: '已删除' });
          router.back();
        }
      }
    })
  }

  // 切换完成状态
  async toggleComplete() {
    if (!this.todo) return;
    const newVal = this.todo.is_completed === 1 ? 0 : 1;

    // ✅ 完成任务时，取消提醒
    if (newVal === 1 && this.todo.reminder_id) {
      await ReminderHelper.cancelReminder(this.todo.reminder_id);
      // 注意：这里可以选择清空 reminder_id，或者保留以便如果用户反悔取消完成时重新激活（比较复杂，暂时先取消）
    }

    // 🛠️ 严格模式修正：显式构造对象，避免使用 spread (...) 造成编译报错
    const updated: TodoModel = {
      id: this.todo.id,
      user_id: this.todo.user_id,
      create_time: this.todo.create_time,
      is_deleted: this.todo.is_deleted,
      content: this.todo.content,
      deadline: this.todo.deadline,
      reminder_id: this.todo.reminder_id,
      is_completed: newVal,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_todo', updated);
    this.todo = updated;
  }

  // 格式化日期显示
  formatDate(date: Date): string {
    return `${date.getFullYear()}年${date.getMonth() + 1}月${date.getDate()}日 ${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
  }

  @Builder TopBar() {
    Row() {
      Button({ type: ButtonType.Normal }) {
        Text('‹').fontSize(32).fontColor('#374151').fontWeight(FontWeight.Lighter).offset({ y: -2 })
      }
      .width(40).height(40).backgroundColor(Color.Transparent)
      .onClick(() => {
        if (this.isEditing) {
          this.isEditing = false;
          // 重置数据
          if (this.todo) {
            this.editContent = this.todo.content;
            this.editCreateTime = new Date(this.todo.create_time);
            if (this.todo.deadline) {
              this.hasDeadline = true;
              this.editDeadline = new Date(this.todo.deadline);
            } else {
              this.hasDeadline = false;
            }
          }
        } else {
          router.back();
        }
      })

      Blank()

      if (this.isEditing) {
        Button('完成')
          .height(32)
          .backgroundColor('#673AB7')
          .fontColor(Color.White)
          .fontSize(14)
          .borderRadius(16)
          .onClick(() => this.handleSave())
      } else {
        Row({ space: 16 }) {
          Text('删除')
            .fontSize(15)
            .fontColor('#EF4444')
            .fontWeight(FontWeight.Medium)
            .onClick(() => this.handleDelete())

          Button('编辑')
            .height(32)
            .backgroundColor('#F3F4F6')
            .fontColor('#374151')
            .fontSize(14)
            .borderRadius(16)
            .onClick(() => this.isEditing = true)
        }
      }
    }
    .width('100%')
    .padding({ left: 12, right: 16, top: 8, bottom: 8 })
    .backgroundColor(Color.White)
  }

  build() {
    Column() {
      this.TopBar()

      if (this.isLoading || !this.todo) {
        Column() {
          LoadingProgress().width(40).height(40).color('#673AB7')
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 24 }) {

            // 1. 创建时间 (头部)
            if (this.isEditing) {
              Row() {
                DateTimePicker({ title: '创建时间', date: $editCreateTime })
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              .padding({ left: 12, right: 12 })
            } else {
              Text(this.formatDate(this.editCreateTime))
                .fontSize(14)
                .fontColor('#9CA3AF')
                .width('100%')
                .textAlign(TextAlign.Center)
            }

            // 2. 任务内容 (核心卡片)
            Column() {
              if (this.isEditing) {
                TextArea({ text: this.editContent, placeholder: '准备做什么？' })
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#374151')
                  .backgroundColor(Color.Transparent)
                  .padding(5)
                  .height(120)
                  .onChange((val) => this.editContent = val)
              } else {
                Text(this.todo.content)
                  .fontSize(22)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.todo.is_completed ? '#9CA3AF' : '#1F2937') // 完成变灰
                  .decoration({
                    type: this.todo.is_completed ? TextDecorationType.LineThrough : TextDecorationType.None,
                    color: '#9CA3AF'
                  })
                  .lineHeight(32)
              }
            }
            .width('100%')
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

            // 3. 截止时间设置
            Column() {
              Row() {
                Row({ space: 8 }) {
                  Text('⏰').fontSize(18)
                  Column() {
                    Text('截止时间').fontSize(16).fontColor('#1F2937')
                    if (this.isEditing) {
                      Text('开启后提醒').fontSize(12).fontColor('#9CA3AF')
                    }
                  }.alignItems(HorizontalAlign.Start)
                }

                Blank()

                if (this.isEditing) {
                  Toggle({ type: ToggleType.Switch, isOn: this.hasDeadline })
                    .selectedColor('#673AB7')
                    .onChange((isOn) => {
                      animateTo({ duration: 200 }, () => {
                        this.hasDeadline = isOn;
                      })
                    })
                } else {
                  // 阅读态：只展示状态或时间
                  if (this.todo.deadline) {
                    Text(this.formatDate(new Date(this.todo.deadline)))
                      .fontSize(14)
                      .fontColor(this.todo.is_completed ? '#9CA3AF' : '#F87171') // 未完成且有DDL标红
                      .fontWeight(this.todo.is_completed ? FontWeight.Normal : FontWeight.Medium)
                  } else {
                    Text('无截止日期').fontSize(14).fontColor('#D1D5DB')
                  }
                }
              }
              .width('100%')

              // 编辑态下展开的时间选择器
              if (this.isEditing && this.hasDeadline) {
                Divider().color('#F3F4F6').margin({ top: 12, bottom: 12 })
                DateTimePicker({ title: '选择时间', date: $editDeadline })
              }
            }
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })

            // 4. 状态切换按钮 (仅在阅读态显示)
            if (!this.isEditing) {
              Button() {
                Row({ space: 8 }) {
                  if (this.todo.is_completed) {
                    Text('✔ 已完成').fontSize(16).fontColor('#10B981').fontWeight(FontWeight.Bold)
                  } else {
                    Text('⭕ 待完成').fontSize(16).fontColor('#6B7280').fontWeight(FontWeight.Medium)
                  }
                }
              }
              .type(ButtonType.Normal)
              .backgroundColor(this.todo.is_completed ? '#ECFDF5' : '#F3F4F6')
              .borderRadius(12)
              .width('100%')
              .height(50)
              .onClick(() => this.toggleComplete())
            }

          }
          .padding({ left: 24, right: 24, bottom: 40 }) // 统一的内边距
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.TopStart)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F8F9FC') // 统一背景色
  }
}