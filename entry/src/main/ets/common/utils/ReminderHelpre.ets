import { reminderAgentManager } from '@kit.BackgroundTasksKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class ReminderHelper {

  /**
   * 🔔 发布日历提醒 (指定具体日期时间)
   * @param title 提醒标题
   * @param targetTime 目标时间戳
   * @returns reminderId (如果失败返回 -1)
   */
  static async publishReminder(title: string, targetTime: number): Promise<number> {
    // 1. 如果时间已经过去了，就不设提醒了
    if (targetTime < Date.now()) {
      return -1;
    }

    const date = new Date(targetTime);

    // 2. 构建提醒请求对象
    const request: reminderAgentManager.ReminderRequestCalendar = {
      reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
      dateTime: {
        year: date.getFullYear(),
        month: date.getMonth() + 1, // 鸿蒙 API 月份是 1-12
        day: date.getDate(),
        hour: date.getHours(),
        minute: date.getMinutes()
      },
      content: title,
      title: 'TimeFlow 待办提醒',
      ringDuration: 0, // 响铃时长(秒)
      snoozeTimes: 0,  // 延迟提醒次数
      timeInterval: 0,
      actionButton: [
        { title: '我知道了', type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }
      ],
      // 想要点击跳转到 App，需要配置 wantAgent，这里暂略，默认点击通知会拉起 App
    };

    try {
      // 3. 发布提醒
      const reminderId = await reminderAgentManager.publishReminder(request);
      console.info(`[ReminderHelper] Published reminder ID: ${reminderId} at ${date.toLocaleString()}`);
      return reminderId;
    } catch (err) {
      console.error(`[ReminderHelper] Publish failed: ${(err as BusinessError).message}`);
      return -1;
    }
  }

  /**
   * 🗑️ 取消提醒
   * @param reminderId 提醒ID
   */
  static async cancelReminder(reminderId?: number) {
    if (reminderId === undefined || reminderId < 0) return;

    try {
      await reminderAgentManager.cancelReminder(reminderId);
      console.info(`[ReminderHelper] Cancelled reminder ID: ${reminderId}`);
    } catch (err) {
      // 提醒可能已经过期或不存在，忽略错误
      console.warn(`[ReminderHelper] Cancel failed (maybe expired): ${(err as BusinessError).message}`);
    }
  }
}