import { router } from '@kit.ArkUI';
import { DBManager } from '../../common/utils/DBManager';
import { BillModel } from '../../common/model/Schema';
import { BILL_TYPES } from '../../common/constants/AppConstants';

@Entry
@Component
struct BillDetailPage {
  @State bill: BillModel | null = null;
  @State isEditing: boolean = false;

  @State editAmount: string = '';
  @State editType: string = '';
  @State editRemark: string = '';

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params['id']) this.loadData(params['id']);
  }

  async loadData(id: string) {
    const data = await DBManager.queryById<BillModel>('local_bill', id);
    if (data) {
      this.bill = data;
      this.editAmount = data.amount.toString();
      this.editType = data.type;
      this.editRemark = data.remark || '';
    }
  }

  async handleSave() {
    if (!this.bill) return;
    const amount = parseFloat(this.editAmount);
    if (isNaN(amount)) return;

    // 🛠️ 严格模式修正：显式构造对象
    const updated: BillModel = {
      id: this.bill.id,
      user_id: this.bill.user_id,
      create_time: this.bill.create_time,
      is_deleted: this.bill.is_deleted,
      // 更新字段
      amount: amount,
      type: this.editType,
      remark: this.editRemark,
      update_time: Date.now(),
      is_dirty: 1
    };

    await DBManager.insertOrUpdate('local_bill', updated);
    this.bill = updated;
    this.isEditing = false;
  }

  async handleDelete() {
    if (!this.bill) return;
    AlertDialog.show({
      title: '确认删除',
      message: '删除这笔账单？',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '删除', fontColor: Color.Red,
        action: async () => {
          await DBManager.deleteLogical('local_bill', this.bill!.id);
          router.back();
        }
      }
    })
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

      if (this.bill) {
        Column({ space: 30 }) {
          if (this.isEditing) {
            TextInput({ text: this.editAmount }).fontSize(40).textAlign(TextAlign.Center)
              .onChange(val => this.editAmount = val)
          } else {
            Text(`¥${this.bill.amount.toFixed(2)}`)
              .fontSize(48).fontWeight(FontWeight.Bold).fontColor('#1F2937')
          }

          if (this.isEditing) {
            Grid() {
              ForEach(BILL_TYPES, (t: string) => {
                GridItem() {
                  Text(t).fontSize(12).padding(8)
                    .backgroundColor(this.editType === t ? '#10B981' : '#F3F4F6')
                    .fontColor(this.editType === t ? 'white' : 'black')
                    .borderRadius(16)
                    .onClick(() => this.editType = t)
                }
              })
            }.height(100).columnsTemplate('1fr 1fr 1fr 1fr')
          } else {
            Row() {
              Text(this.bill.type).fontSize(16).padding(8).backgroundColor('#E8F5E9').fontColor('#2E7D32').borderRadius(8)
            }
          }

          if (this.isEditing) {
            TextInput({ text: this.editRemark, placeholder: '备注' }).onChange(val => this.editRemark = val)
          } else {
            Text(this.bill.remark || '无备注').fontSize(14).fontColor('#6B7280')
          }
        }
        .padding(20)
        .width('100%')
      }
    }
    .height('100%').backgroundColor(Color.White)
  }
}