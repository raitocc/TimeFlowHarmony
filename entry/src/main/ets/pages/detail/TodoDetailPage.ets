import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { TodoModel } from '../../common/model/Schema';

@Entry
@Component
struct TodoDetailPage {
  @State todo: TodoModel | null = null;
  @State isEditing: boolean = false;

  @State editContent: string = '';
  @State editDeadline: Date = new Date();
  @State hasDeadline: boolean = false;

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params['id']) this.loadData(params['id']);
  }

  async loadData(id: string) {
    const data = await DBManager.queryById<TodoModel>('local_todo', id);
    if (data) {
      this.todo = data;
      this.editContent = data.content;
      if (data.deadline) {
        this.editDeadline = new Date(data.deadline);
        this.hasDeadline = true;
      }
    }
  }

  async handleSave() {
    if (!this.todo) return;

    // 🛠️ 严格模式修正：显式构造对象
    const updated: TodoModel = {
      id: this.todo.id,
      user_id: this.todo.user_id,
      create_time: this.todo.create_time,
      is_deleted: this.todo.is_deleted,
      is_completed: this.todo.is_completed, // 保持完成状态不变
      // 更新字段
      content: this.editContent,
      deadline: this.hasDeadline ? this.editDeadline.getTime() : undefined,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_todo', updated);
    this.todo = updated;
    this.isEditing = false;
  }

  async handleDelete() {
    if (!this.todo) return;
    await DBManager.deleteLogical('local_todo', this.todo.id);
    router.back();
  }

  async toggleComplete() {
    if (!this.todo) return;
    const newVal = this.todo.is_completed === 1 ? 0 : 1;

    // 🛠️ 严格模式修正：显式构造对象
    const updated: TodoModel = {
      id: this.todo.id,
      user_id: this.todo.user_id,
      create_time: this.todo.create_time,
      is_deleted: this.todo.is_deleted,
      content: this.todo.content,
      deadline: this.todo.deadline,
      // 更新字段
      is_completed: newVal,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_todo', updated);
    this.todo = updated;
  }

  build() {
    Column() {
      Row() {
        Button('←').onClick(() => router.back()).backgroundColor('transparent').fontColor('black')
        Blank()
        if (this.isEditing) {
          Button('保存').onClick(() => this.handleSave()).backgroundColor('#673AB7').height(28)
        } else {
          Text('删除').fontColor('red').onClick(() => this.handleDelete()).margin({ right: 16 })
          Button('编辑').onClick(() => this.isEditing = true).backgroundColor('#F3F4F6').fontColor('black').height(28)
        }
      }.width('100%').padding(16)

      if (this.todo) {
        Column({ space: 20 }) {
          Button(this.todo.is_completed ? '已完成' : '待完成')
            .backgroundColor(this.todo.is_completed ? '#10B981' : '#E5E7EB')
            .fontColor(this.todo.is_completed ? 'white' : '#6B7280')
            .width('100%')
            .onClick(() => this.toggleComplete())

          if (this.isEditing) {
            TextArea({ text: this.editContent }).height(100).onChange(val => this.editContent = val)
          } else {
            Text(this.todo.content)
              .fontSize(20)
              .fontWeight(FontWeight.Medium)
              .decoration({ type: this.todo.is_completed ? TextDecorationType.LineThrough : TextDecorationType.None, color: '#9CA3AF' })
          }

          Row() {
            Text('截止时间: ').fontColor('#6B7280')
            if (this.isEditing) {
              Toggle({ type: ToggleType.Switch, isOn: this.hasDeadline })
                .onChange(val => this.hasDeadline = val)
            } else {
              Text(this.todo.deadline ? new Date(this.todo.deadline).toLocaleString() : '无')
            }
          }
        }.padding(20)
      }
    }
    .height('100%').backgroundColor(Color.White)
  }
}