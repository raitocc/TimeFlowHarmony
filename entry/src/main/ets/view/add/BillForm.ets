import { BILL_TYPES } from '../../common/constants/AppConstants';
import { HttpUtil } from '../../common/utils/HttpUtil';
import { DateTimePicker } from '../DateTimePicker';


// 定义 AI 解析返回的数据结构
interface BillParseResult {
  amount: number;
  type: string;
  remark: string;
}

interface BillParsePayload {
  content: string;
}



// ✨ 新增：自定义语音输入模拟弹窗
@CustomDialog
struct VoiceInputDialog {
  controller: CustomDialogController;
  onAccept: (value: string) => void = () => {};
  @State inputValue: string = '';

  build() {
    Column() {
      Text('🎙️ 智能记账')
        .fontSize(18).fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 }).width('100%')

      TextInput({ text: this.inputValue, placeholder: '例如：打车花了25块钱' })
        .height(48)
        .borderRadius(8)
        .backgroundColor('#F3F4F6')
        .onChange((value: string) => { this.inputValue = value; })
        .margin({ bottom: 24 })

      Row({ space: 12 }) {
        Button('取消')
          .onClick(() => this.controller.close())
          .backgroundColor('#F3F4F6').fontColor('#6B7280')
          .layoutWeight(1)

        Button('识别')
          .onClick(() => {
            if (this.inputValue.trim()) {
              this.onAccept(this.inputValue);
            }
            this.controller.close();
          })
          .backgroundColor('#673AB7').fontColor(Color.White)
          .layoutWeight(1)
      }
    }
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }
}

@Component
export struct BillForm {
  @Link time: Date;
  @Link amount: string;
  @Link type: string;
  @Link remark: string;
  @State isAiProcessing: boolean = false;

  // 定义弹窗控制器
  voiceDialogController: CustomDialogController | null = null;


  // 处理语音/文本智能解析
  handleVoiceInput() {
    // 初始化并打开自定义弹窗
    this.voiceDialogController = new CustomDialogController({
      builder: VoiceInputDialog({
        onAccept: (value: string) => {
          this.parseBillByAi(value);
        }
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true,
      customStyle: false
    });

    this.voiceDialogController.open();
  }

  async parseBillByAi(text: string) {
    this.isAiProcessing = true;
    this.getUIContext().getPromptAction().showToast({ message: 'AI 正在分析账单...' });

    try {
      // 2. 调用后端 LLM 解析接口
      const payload: BillParsePayload = { content: text };
      const result = await HttpUtil.post<BillParseResult>('/ai/bill/parse', payload);

      // 3. 自动回填表单
      if (result) {
        // 动画效果更新数据
        animateTo({ duration: 400, curve: Curve.FastOutSlowIn }, () => {
          if (result.amount) {
            this.amount = result.amount.toString();
          }
          if (result.type) {
            this.type = result.type;
          }
          if (result.remark) {
            this.remark = result.remark;
          }
        });

        this.getUIContext().getPromptAction().showToast({ message: '已智能填充 ✨' });
      }
    } catch (err) {
      this.getUIContext().getPromptAction().showToast({ message: '识别失败: ' + err.message });
      console.error('AI Bill Error:', err);
    } finally {
      this.isAiProcessing = false;
    }
  }

  build() {
    Column({ space: 24 }) {
      DateTimePicker({ title: '入账时间', date: $time })

      // 金额输入 (居中大字)
      Column() {
        Text('支出金额').fontSize(14).fontColor('#9CA3AF').margin({ bottom: 8 })
        Row() {
          Text('¥').fontSize(26).fontWeight(FontWeight.Bold).fontColor('#1F2937').margin({ top: 4 })
          TextInput({ placeholder: '0.00', text: this.amount })
            .type(InputType.NUMBER_DECIMAL)
            .fontSize(34)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1F2937')
            .caretColor('#673AB7')
            .backgroundColor(Color.Transparent)
            .width('70%')
            .textAlign(TextAlign.Center)
            .onChange((val) => this.amount = val)
        }
        .justifyContent(FlexAlign.Center)
        .padding({ bottom: 10 })
        .border({ width: { bottom: 1 }, color: '#E5E7EB' })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      // ✨ AI 语音入口
      Button({ type: ButtonType.Normal }) {
        Row({ space: 6 }) {
          if (this.isAiProcessing) {
            LoadingProgress().width(16).height(16).color('#6B7280')
            Text('正在分析...').fontSize(14).fontColor('#6B7280')
          } else {
            Text('🎙️').fontSize(16)
            Text('按住说话 智能记账').fontSize(14).fontColor('#6B7280')
          }
        }
      }
      .width('100%')
      .height(44)
      .backgroundColor('#F3F4F6')
      .borderRadius(22)
      .onClick(() => this.handleVoiceInput())
      .enabled(!this.isAiProcessing) // 处理中禁用

      // 类型选择 (Grid 布局优化)
      Column({ space: 12 }) {
        Text('消费类型').fontSize(14).fontColor('#6B7280')
        Grid() {
          ForEach(BILL_TYPES, (type: string) => {
            GridItem() {
              Text(type)
                .fontSize(13)
                .fontColor(this.type === type ? '#FFFFFF' : '#4B5563')
                .backgroundColor(this.type === type ? '#673AB7' : '#F3F4F6') // 选中紫色
                .width('100%')
                .height(40)
                .textAlign(TextAlign.Center)
                .borderRadius(10)
                .fontWeight(this.type === type ? FontWeight.Medium : FontWeight.Normal)
                .onClick(() => this.type = type)
                .animation({ duration: 200 })
            }
          })
        }
        .columnsTemplate('1fr 1fr 1fr 1fr')
        .rowsGap(12)
        .columnsGap(12)
        .height(160)
      }

      // 备注
      TextInput({ placeholder: '📝 添加备注 (选填)', text: this.remark })
        .backgroundColor('#F9FAFB')
        .height(50)
        .borderRadius(12)
        .fontSize(14)
        .onChange((val) => this.remark = val)
    }
    .padding(20)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin(16)
    .shadow({ radius: 8, color: '#0A000000', offsetY: 2 })
  }
}