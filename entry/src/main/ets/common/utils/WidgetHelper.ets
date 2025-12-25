import formProvider from '@ohos.app.form.formProvider';
import formBindingData from '@ohos.app.form.formBindingData';
import { DBManager } from './DBManager';
import { WidgetStore } from './WidgetStore';
import { BillModel, DiaryModel, TodoModel } from '../model/Schema';
import common from '@ohos.app.ability.common';

interface WidgetData {
  dateStr: string;
  todoCount: number;
  expenseStr: string;
  moodEmoji: string;
}

export class WidgetHelper {

  /**
   * 🚀 核心方法：刷新所有已添加的桌面卡片
   * @param context 应用上下文 (UIAbilityContext)
   */
  static async refreshAllCards(context: common.Context) {
    try {
      console.info('[WidgetHelper] Start refreshing all cards...');

      // 1. 获取所有保存的 FormID
      const formIds = await WidgetStore.getAllFormIds(context);
      if (!formIds || formIds.length === 0) {
        console.warn('[WidgetHelper] No cards to refresh.');
        return;
      }

      // 2. 重新查询最新数据 (今日数据)
      // 确保 DB 已初始化 (防止极少数情况下未初始化)
      await DBManager.init(context);

      const now = new Date();
      const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
      const todayEnd = todayStart + 86400000;

      // --- 计算待办 ---
      const todos = await DBManager.queryAll<TodoModel>('local_todo');
      const todoCount = todos.filter(t => t.is_completed === 0).length;

      // --- 计算消费 ---
      const bills = await DBManager.queryAll<BillModel>('local_bill');
      let expense = 0;
      bills.forEach(b => {
        if (b.create_time >= todayStart && b.create_time < todayEnd) {
          expense += b.amount;
        }
      });

      // --- 计算心情 ---
      const diaries = await DBManager.queryAll<DiaryModel>('local_diary');
      let mood = 'happy';
      // 筛选今日日记
      const todayDiaries = diaries.filter(d => d.create_time >= todayStart && d.create_time < todayEnd);
      if (todayDiaries.length > 0) {
        // 取最新的一条
        mood = todayDiaries[0].mood;
      }

      // 3. 构造刷新数据
      let formData: WidgetData = {
        dateStr: `${now.getMonth() + 1}月${now.getDate()}日`,
        todoCount: todoCount,
        expenseStr: `¥${Math.round(expense)}`, // 取整更美观
        moodEmoji: WidgetHelper.getMoodEmoji(mood)
      };

      const bindingData = formBindingData.createFormBindingData(formData);

      // 4. 循环推送更新
      for (const formId of formIds) {
        try {
          await formProvider.updateForm(formId, bindingData);
          console.info(`[WidgetHelper] Refreshed card: ${formId}`);
        } catch (e) {
          // 如果卡片已经被用户移除了，但 ID 还在缓存里，可能会报错，这里捕获之
          console.warn(`[WidgetHelper] Failed to refresh card ${formId}, maybe removed?`);
          // 可选：如果报错，可以考虑从 WidgetStore 移除该 ID
          // WidgetStore.removeFormId(context, formId);
        }
      }

      console.info('[WidgetHelper] All cards refreshed successfully ✨');

    } catch (err) {
      console.error(`[WidgetHelper] Critical Error: ${JSON.stringify(err)}`);
    }
  }

  // 辅助：心情转 Emoji
  private static getMoodEmoji(mood: string): string {
    const map: Record<string, string> = {
      'happy': '😊', 'sad': '😔', 'calm': '🌿', 'angry': '😠', 'excited': '😆'
    };
    return map[mood] || '😊';
  }
}