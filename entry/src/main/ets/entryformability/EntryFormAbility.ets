import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { DBManager } from '../common/utils/DBManager';
import { BillModel, DiaryModel, TodoModel } from '../common/model/Schema';
import { WidgetStore } from '../common/utils/WidgetStore';

interface formdata {
  dateStr: string;
  todoCount: number;
  expenseStr: string;
  moodEmoji: string;
}

export default class EntryFormAbility extends FormExtensionAbility {
  onAddForm(want: Want) {
    console.info('[EntryFormAbility] onAddForm');

    // 1. 初始化数据库
    // this.context 是 FormExtensionContext，现在 DBManager.init 支持了
    this.updateCardDataWrap(want);
    if (want.parameters) {

      let formId :string = want.parameters[formInfo.FormParam.IDENTITY_KEY] as string;
      WidgetStore.addFormId(this.context,formId);
    }


    // 返回默认数据，避免卡片白屏
    let formData: formdata = {
      dateStr: this.getTodayStr(),
      todoCount: 0,
      expenseStr: '¥0',
      moodEmoji: '😊'
    };
    return formBindingData.createFormBindingData(formData);
  }

  onCastToNormalForm(formId: string) {
  }

  onUpdateForm(formId: string) {
    console.info('[EntryFormAbility] onUpdateForm');
    this.updateCardData(formId);
  }

  onFormEvent(formId: string, message: string) {
  }

  onRemoveForm(formId: string) {
    WidgetStore.removeFormId(this.context,formId)
  }

  onAcquireFormState(want: Want) {
    return formInfo.FormState.READY;
  }

  // 🛠️ 辅助方法：处理 onAddForm 中的异步更新和参数校验
  async updateCardDataWrap(want: Want) {
    // 🛠️ 修复：安全访问 parameters
    if (want.parameters) {
      const formId = want.parameters['ohos.extra.param.key.form_identity'] as string;
      if (formId) {
        await this.updateCardData(formId);
      }
    }
  }

  // 核心：读取数据库并更新卡片
  async updateCardData(formId: string) {
    try {
      // 确保 DB 初始化
      await DBManager.init(this.context);

      const now = new Date();
      const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
      const todayEnd = todayStart + 86400000;

      // 1. 查询待办 (未完成)
      const todos = await DBManager.queryAll<TodoModel>('local_todo');
      const todoCount = todos.filter(t => t.is_completed === 0).length;

      // 2. 查询今日账单
      const bills = await DBManager.queryAll<BillModel>('local_bill');
      let expense = 0;
      bills.forEach(b => {
        if (b.create_time >= todayStart && b.create_time < todayEnd) {
          expense += b.amount;
        }
      });

      // 3. 查询今日心情 (取最后一条)
      const diaries = await DBManager.queryAll<DiaryModel>('local_diary');
      let mood = 'happy'; // 默认
      const todayDiaries = diaries.filter(d => d.create_time >= todayStart && d.create_time < todayEnd);
      if (todayDiaries.length > 0) {
        mood = todayDiaries[0].mood; // 取第一条或最新一条
      }

      // 4. 构造数据对象
      let formData: formdata = {
        dateStr: this.getTodayStr(),
        todoCount: todoCount,
        expenseStr: `¥${Math.round(expense)}`,
        moodEmoji: this.getMoodEmoji(mood)
      };

      // 5. 推送更新
      let formInfo = formBindingData.createFormBindingData(formData);
      await formProvider.updateForm(formId, formInfo);
      console.info(`[EntryFormAbility] Updated card ${formId} success: ${JSON.stringify(formData)}`);

    } catch (err) {
      console.error(`[EntryFormAbility] Update failed: ${err.message}`);
    }
  }

  // 工具：获取今日日期字符串
  getTodayStr(): string {
    const date = new Date();
    return `${date.getMonth() + 1}月${date.getDate()}日`;
  }

  // 工具：心情转 Emoji
  getMoodEmoji(mood: string): string {
    const map: Record<string, string> = {
      'happy': '😊',
      'sad': '😔',
      'calm': '🌿',
      'angry': '😠',
      'excited': '😆'
    };
    return map[mood] || '😊';
  }
}