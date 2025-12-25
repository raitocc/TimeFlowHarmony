import preferences from '@ohos.data.preferences';
import { BusinessError } from '@kit.BasicServicesKit';

const PREF_NAME = 'widget_prefs';
const KEY_FORM_IDS = 'form_ids';

export class WidgetStore {
  // 保存 FormID
  static async addFormId(context: Context, formId: string) {
    try {
      const pref = await preferences.getPreferences(context, PREF_NAME);
      const ids = (await pref.get(KEY_FORM_IDS, [])) as string[];
      if (!ids.includes(formId)) {
        ids.push(formId);
        await pref.put(KEY_FORM_IDS, ids);
        await pref.flush();
        console.info(`[WidgetStore] Saved formId: ${formId}`);
      }
    } catch (err) {
      console.error(`[WidgetStore] Failed to save formId: ${err}`);
    }
  }

  // 移除 FormID
  static async removeFormId(context: Context, formId: string) {
    try {
      const pref = await preferences.getPreferences(context, PREF_NAME);
      const ids = (await pref.get(KEY_FORM_IDS, [])) as string[];
      const newIds = ids.filter(id => id !== formId);
      await pref.put(KEY_FORM_IDS, newIds);
      await pref.flush();
      console.info(`[WidgetStore] Removed formId: ${formId}`);
    } catch (err) {
      console.error(`[WidgetStore] Failed to remove formId: ${err}`);
    }
  }

  // 获取所有 FormID
  static async getAllFormIds(context: Context): Promise<string[]> {
    try {
      const pref = await preferences.getPreferences(context, PREF_NAME);
      return (await pref.get(KEY_FORM_IDS, [])) as string[];
    } catch (err) {
      return [];
    }
  }
}