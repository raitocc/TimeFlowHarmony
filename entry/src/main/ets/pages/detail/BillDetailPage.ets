import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { BillModel } from '../../common/model/Schema';
import { BILL_TYPES } from '../../common/constants/AppConstants';
import { DateTimePicker } from '../../view/DateTimePicker';

@Entry
@Component
struct BillDetailPage {
  @State bill: BillModel | null = null;
  @State isEditing: boolean = false;
  @State isLoading: boolean = true;

  // 编辑态临时数据
  @State editAmount: string = '';
  @State editType: string = '';
  @State editRemark: string = '';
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
    const data = await DBManager.queryById<BillModel>('local_bill', id);
    if (data) {
      this.bill = data;
      this.editAmount = data.amount.toString();
      this.editType = data.type;
      this.editRemark = data.remark || '';
      this.editTime = new Date(data.create_time);
    }
    this.isLoading = false;
  }

  async handleSave() {
    if (!this.bill) return;

    const amount = parseFloat(this.editAmount);
    if (isNaN(amount) || amount <= 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请输入有效金额' });
      return;
    }

    const updated: BillModel = {
      id: this.bill.id,
      user_id: this.bill.user_id,
      create_time: this.editTime.getTime(),
      is_deleted: this.bill.is_deleted,
      amount: amount,
      type: this.editType,
      remark: this.editRemark,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_bill', updated);
    this.bill = updated;
    this.isEditing = false;
    this.getUIContext().getPromptAction().showToast({ message: '账单已更新 💰' });
  }

  async handleDelete() {
    if (!this.bill) return;

    AlertDialog.show({
      title: '删除账单',
      message: '确定要删除这笔记录吗？',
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
          await DBManager.deleteLogical('local_bill', this.bill!.id);
          this.getUIContext().getPromptAction().showToast({ message: '已删除' });
          router.back();
        }
      }
    })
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
          if (this.bill) {
            this.editAmount = this.bill.amount.toString();
            this.editType = this.bill.type;
            this.editRemark = this.bill.remark || '';
            this.editTime = new Date(this.bill.create_time);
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

      if (this.isLoading || !this.bill) {
        Column() {
          LoadingProgress().width(40).height(40).color('#673AB7')
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        // 主内容区
        Column() {
          // 给整个内容区加上左右 Padding，防止贴边
          Column({ space: 32 }) {

            // 1. 日期显示
            if (this.isEditing) {
              Row() {
                DateTimePicker({ title: '入账时间', date: $editTime })
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              // ✨ 修复：增加额外的 Padding，让日期选择器不要太靠边
              .padding({ left: 12, right: 12 })
            } else {
              Text(`${this.editTime.getFullYear()}年${this.editTime.getMonth() + 1}月${this.editTime.getDate()}日 ${this.editTime.getHours().toString().padStart(2,'0')}:${this.editTime.getMinutes().toString().padStart(2,'0')}`)
                .fontSize(14)
                .fontColor('#9CA3AF')
                .backgroundColor('#F9FAFB')
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(20)
            }

            // 2. 金额显示
            Column() {
              if (this.isEditing) {
                Text('支出金额').fontSize(14).fontColor('#9CA3AF').margin({ bottom: 8 })
                Row() {
                  Text('¥').fontSize(24).fontWeight(FontWeight.Bold).fontColor('#1F2937').margin({ top: 8 })
                  TextInput({ text: this.editAmount })
                    .type(InputType.NUMBER_DECIMAL)
                    .fontSize(30)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#1F2937')
                    .caretColor('#673AB7')
                    .backgroundColor(Color.Transparent)
                    .textAlign(TextAlign.Center)
                    .width('60%')
                    // ✨✨✨ 核心：InputFilter 完美限制两位小数 ✨✨✨
                    // 正则说明：
                    // ^       : 开头
                    // \d* : 任意个数字
                    // \.?     : 可选的小数点
                    // \d{0,2} : 小数点后最多0到2位数字
                    // $       : 结尾
                    .inputFilter('^\\d*\\.?\\d{0,2}$', (val) => {
                      // 这里可以弹窗提示 "最多两位小数"，也可以什么都不做（静默拦截）
                    })
                    .onChange((val) => {
                      this.editAmount = val;
                    })
                }
                .justifyContent(FlexAlign.Center)
                .border({ width: { bottom: 1 }, color: '#E5E7EB' })
                .padding({ bottom: 8 })
              } else {
                Text('支出')
                  .fontSize(14)
                  .fontColor('#9CA3AF')
                  .margin({ bottom: 4 })

                Row({ space: 4 }) {
                  Text('¥').fontSize(32).fontWeight(FontWeight.Medium).fontColor('#1F2937').margin({ top: 12 })
                  Text(parseFloat(this.editAmount).toFixed(2)) // 强制两位小数显示
                    .fontSize(48)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#1F2937')
                }
                .alignItems(VerticalAlign.Bottom)
              }
            }

            // 3. 分类选择
            if (this.isEditing) {
              Column({ space: 12 }) {
                Text('消费类型').fontSize(14).fontColor('#9CA3AF')
                Grid() {
                  ForEach(BILL_TYPES, (type: string) => {
                    GridItem() {
                      Text(type)
                        .fontSize(13)
                        .fontColor(this.editType === type ? '#FFFFFF' : '#4B5563')
                        .backgroundColor(this.editType === type ? '#673AB7' : '#F3F4F6')
                        .width('100%')
                        .height(36)
                        .textAlign(TextAlign.Center)
                        .borderRadius(18)
                        .fontWeight(this.editType === type ? FontWeight.Medium : FontWeight.Normal)
                        .onClick(() => this.editType = type)
                        .animation({ duration: 200 })
                    }
                  })
                }
                .columnsTemplate('1fr 1fr 1fr 1fr')
                .rowsGap(12)
                .columnsGap(12)
                .height(160)
              }
              .width('100%')
            } else {
              // 阅读态：大分类图标
              Column({ space: 8 }) {
                Stack() {
                  Circle({ width: 64, height: 64 }).fill('#EDE7F6')
                  Text('💰').fontSize(32)
                }
                Text(this.editType)
                  .fontSize(18)
                  .fontWeight(FontWeight.Medium)
                  .fontColor('#374151')
              }
            }

            // 4. 备注
            if (this.isEditing) {
              TextInput({ text: this.editRemark, placeholder: '📝 添加备注...' })
                .backgroundColor('#F9FAFB')
                .height(50)
                .borderRadius(12)
                .textAlign(TextAlign.Center)
                .onChange((val) => this.editRemark = val)
                .width('100%') // 撑满
            } else if (this.editRemark) {
              Text(this.editRemark)
                .fontSize(16)
                .fontColor('#6B7280')
                .padding({ left: 24, right: 24 })
                .textAlign(TextAlign.Center)
            } else {
              Text('暂无备注')
                .fontSize(14)
                .fontColor('#D1D5DB')
            }

          }
          // 给主容器添加 Padding，防止贴边
          .padding({ left: 24, right: 24 })
          .width('100%')
          .height('90%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .layoutWeight(1)
        .backgroundColor(Color.White)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}