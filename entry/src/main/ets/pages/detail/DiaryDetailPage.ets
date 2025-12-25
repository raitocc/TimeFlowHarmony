import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { DiaryModel } from '../../common/model/Schema';
import { MOOD_LIST } from '../../common/constants/AppConstants';

@Entry
@Component
struct DiaryDetailPage {
  @State diary: DiaryModel | null = null;
  @State isEditing: boolean = false;
  @State isLoading: boolean = true;

  @State editContent: string = '';
  @State editMood: string = '';
  @State editWeather: string = '';

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    const id = params['id'];
    if (id) {
      this.loadData(id);
    }
  }

  async loadData(id: string) {
    this.isLoading = true;
    const data = await DBManager.queryById<DiaryModel>('local_diary', id);
    if (data) {
      this.diary = data;
      this.editContent = data.content;
      this.editMood = data.mood;
      this.editWeather = data.weather || 'sunny';
    }
    this.isLoading = false;
  }

  async handleSave() {
    if (!this.diary) return;

    // 🛠️ 严格模式修正：显式构造对象，禁止使用 spread (...)
    const updatedDiary: DiaryModel = {
      id: this.diary.id,
      user_id: this.diary.user_id,
      create_time: this.diary.create_time,
      is_deleted: this.diary.is_deleted,
      images: this.diary.images,
      // 更新字段
      content: this.editContent,
      mood: this.editMood,
      weather: this.editWeather,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_diary', updatedDiary);
    this.diary = updatedDiary;
    this.isEditing = false;
    this.getUIContext().getPromptAction().showToast({ message: '修改已保存' });
  }

  async handleDelete() {
    if (!this.diary) return;

    AlertDialog.show({
      title: '删除确认',
      message: '确定要删除这条日记吗？此操作无法撤销。',
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '删除',
        fontColor: Color.Red,
        action: async () => {
          await DBManager.deleteLogical('local_diary', this.diary!.id);
          router.back();
          this.getUIContext().getPromptAction().showToast({ message: '已删除' });
        }
      }
    })
  }

  @Builder TopBar() {
    Row() {
      Button({ type: ButtonType.Circle }) {
        Text('←').fontSize(18)
      }
      .width(32).height(32).backgroundColor('#F3F4F6')
      .onClick(() => router.back())

      Blank()

      if (this.isEditing) {
        Button('保存')
          .height(30).fontSize(13).backgroundColor('#673AB7')
          .onClick(() => this.handleSave())
      } else {
        Row({ space: 12 }) {
          // 这里可以换成 Image，为了简单先用 Text
          Text('🗑️').fontSize(18).onClick(() => this.handleDelete())

          Button('编辑')
            .height(30).fontSize(13).backgroundColor('#F3F4F6').fontColor('#333')
            .onClick(() => this.isEditing = true)
        }
      }
    }
    .width('100%')
    .padding(16)
  }

  build() {
    Column() {
      this.TopBar()

      if (this.isLoading || !this.diary) {
        LoadingProgress().width(50).height(50).margin({ top: 100 })
      } else {
        Scroll() {
          Column({ space: 20 }) {
            Text(new Date(this.diary.create_time).toLocaleString())
              .fontSize(12).fontColor('#9CA3AF')
              .width('100%').textAlign(TextAlign.Center)

            if (this.isEditing) {
              Row({ space: 10 }) {
                ForEach(MOOD_LIST, (m: Record<string, string>) => {
                  Text(m.emoji as string)
                    .fontSize(24)
                    .backgroundColor(this.editMood === m.key ? '#FFF9C4' : 'transparent')
                    .borderRadius(8)
                    .padding(4)
                    .onClick(() => this.editMood = m.key as string)
                })
              }.width('100%').justifyContent(FlexAlign.Center)
            } else {
              Stack() {
                Circle({ width: 80, height: 80 }).fill('#FFF9C4').opacity(0.5)
                Text(this.getEmoji(this.diary.mood)).fontSize(40)
              }
            }

            if (this.isEditing) {
              TextArea({ text: this.editContent })
                .height(300)
                .backgroundColor('#F9FAFB')
                .borderRadius(12)
                .onChange((val) => this.editContent = val)
            } else {
              Text(this.diary.content)
                .fontSize(16)
                .lineHeight(28)
                .fontColor('#374151')
                .width('100%')
                .padding(4)
            }
          }
          .padding(20)
        }
        .layoutWeight(1)
      }
    }
    .width('100%').height('100%').backgroundColor(Color.White)
  }

  getEmoji(key: string): string {
    const found = MOOD_LIST.find(m => m.key === key);
    return found ? found.emoji as string : '😐';
  }
}