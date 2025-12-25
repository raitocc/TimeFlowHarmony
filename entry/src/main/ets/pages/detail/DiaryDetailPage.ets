import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { DiaryModel } from '../../common/model/Schema';
import { MOOD_LIST, WEATHER_LIST } from '../../common/constants/AppConstants';
import { DateTimePicker } from '../../view/DateTimePicker';

@Entry
@Component
struct DiaryDetailPage {
  @State diary: DiaryModel | null = null;
  @State isEditing: boolean = false;
  @State isLoading: boolean = true;

  @State editContent: string = '';
  @State editMood: string = '';
  @State editWeather: string = '';
  @State editTime: Date = new Date();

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
      this.editTime = new Date(data.create_time);
    }
    this.isLoading = false;
  }

  async handleSave() {
    if (!this.diary) return;

    const updatedDiary: DiaryModel = {
      id: this.diary.id,
      user_id: this.diary.user_id,
      create_time: this.editTime.getTime(),
      is_deleted: this.diary.is_deleted,
      images: this.diary.images,
      content: this.editContent,
      mood: this.editMood,
      weather: this.editWeather,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_diary', updatedDiary);
    this.diary = updatedDiary;
    this.isEditing = false;
    this.getUIContext().getPromptAction().showToast({ message: '修改已保存 ✨' });
  }

  async handleDelete() {
    if (!this.diary) return;

    AlertDialog.show({
      title: '删除日记',
      message: '确定要删除这条美好的回忆吗？',
      autoCancel: true,
      alignment: DialogAlignment.Bottom,
      offset: { dx: 0, dy: -20 },
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '确认删除',
        fontColor: '#D32F2F',
        action: async () => {
          await DBManager.deleteLogical('local_diary', this.diary!.id);
          this.getUIContext().getPromptAction().showToast({ message: '已删除' });
          router.back();
        }
      }
    })
  }

  getMoodEmoji(key: string): string {
    const found = MOOD_LIST.find(m => m.key === key);
    return found ? found.emoji as string : '😊';
  }

  getWeatherEmoji(key: string): string {
    const found = WEATHER_LIST.find(w => w.key === key);
    return found ? found.emoji as string : '☀️';
  }

  formatTime(date: Date): string {
    return `${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
  }

  // 格式化完整日期：2025年5月23日 12:30
  formatFullDateTime(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString();
    const d = date.getDate().toString();
    const time = this.formatTime(date);
    return `${y}年${m}月${d}日 ${time}`;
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
          if (this.diary) {
            this.editContent = this.diary.content;
            this.editMood = this.diary.mood;
            this.editTime = new Date(this.diary.create_time);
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

      if (this.isLoading || !this.diary) {
        Column() {
          LoadingProgress().width(40).height(40).color('#673AB7')
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // === 头部信息 ===
            Column({ space: 16 }) {
              if (this.isEditing) {
                // 编辑态：日期选择器
                Row() {
                  DateTimePicker({ title: '日期', date: $editTime })
                }
                .width('100%')
                .padding({ top: 4, bottom: 4 })
              } else {
                // 阅读态：标准日期显示 (修复样式问题)
                Text(this.formatFullDateTime(this.editTime))
                  .fontSize(24)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#374151')
                  .width('100%')
              }

              // 心情与天气
              if (this.isEditing) {
                // 编辑态：选择列表
                Column({ space: 12 }) {
                  Row() {
                    Text('心情').fontSize(14).fontColor('#9CA3AF').width(40)
                    List({ space: 8 }) {
                      ForEach(MOOD_LIST, (item: Record<string, string>) => {
                        ListItem() {
                          Text(item.emoji as string)
                            .fontSize(24)
                            .padding(8)
                            .backgroundColor(this.editMood === item.key ? '#FFF9C4' : '#F9FAFB')
                            .borderRadius(12)
                            .onClick(() => this.editMood = item.key as string)
                        }
                      })
                    }
                    .listDirection(Axis.Horizontal)
                    .scrollBar(BarState.Off)
                    .layoutWeight(1)
                  }

                  Row() {
                    Text('天气').fontSize(14).fontColor('#9CA3AF').width(40)
                    List({ space: 8 }) {
                      ForEach(WEATHER_LIST, (item: Record<string, string>) => {
                        ListItem() {
                          Text(item.emoji as string)
                            .fontSize(20)
                            .padding(8)
                            .backgroundColor(this.editWeather === item.key ? '#E0F2FE' : '#F9FAFB')
                            .borderRadius(12)
                            .opacity(this.editWeather === item.key ? 1 : 0.6)
                            .onClick(() => this.editWeather = item.key as string)
                        }
                      })
                    }
                    .listDirection(Axis.Horizontal)
                    .scrollBar(BarState.Off)
                    .layoutWeight(1)
                  }
                }
                .padding(12)
                .backgroundColor(Color.White)
                .borderRadius(16)
                .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })
              } else {
                // 阅读态：胶囊展示
                Row({ space: 12 }) {
                  Row({ space: 6 }) {
                    Text(this.getMoodEmoji(this.editMood)).fontSize(20)
                    Text(this.editMood).fontSize(14).fontColor('#6B7280')
                  }
                  .padding({ left: 12, right: 16, top: 6, bottom: 6 })
                  .backgroundColor('#FFF9C4')
                  .borderRadius(20)

                  Row({ space: 6 }) {
                    Text(this.getWeatherEmoji(this.editWeather)).fontSize(20)
                    Text(this.editWeather).fontSize(14).fontColor('#6B7280')
                  }
                  .padding({ left: 12, right: 16, top: 6, bottom: 6 })
                  .backgroundColor('#E0F2FE')
                  .borderRadius(20)
                }
              }
            }
            .width('100%')
            .padding({ left: 20, right: 20, top: 10, bottom: 10 })

            Divider()
              .color('#F3F4F6')
              .margin({ top: 16, bottom: 16, left: 20, right: 20 })

            // === 内容区域 ===
            if (this.isEditing) {
              TextArea({ text: this.editContent })
                .fontSize(16)
                .lineHeight(28)
                .fontColor('#374151')
                .backgroundColor('#FEFBF6')
                .borderRadius(0)
                .padding(20)
                .onChange((val: string) => this.editContent = val)
            } else {
              Text(this.diary.content)
                .fontSize(16)
                .lineHeight(28)
                .fontColor('#374151')
                .width('100%')
                .padding({ left: 20, right: 20, bottom: 50 })
            }
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.TopStart)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}