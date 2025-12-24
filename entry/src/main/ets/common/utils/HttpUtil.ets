import http from '@ohos.net.http';
import { UserStore } from './UserStore';
import { BusinessError } from '@kit.BasicServicesKit';
import { BaseResponse } from '../model/Models';

// ⚠️ 记得替换你的 IP
const BASE_URL = "http://10.138.25.88:8080";

export class HttpUtil {
  // 核心改动：不再使用静态 context，防止内存泄漏或未初始化问题
  // 这里我们简化处理，Toast 暂时使用 console 打印，
  // 或者在页面层处理错误，保持 Util 纯净。
  // 如果必须弹窗，需要从页面传入 UIContext。

  /**
   * 泛型请求方法
   * @param url 接口路径
   * @param method 请求方法
   * @param data 请求参数
   */
  static async request<T>(url: string, method: http.RequestMethod, data?: Object): Promise<T> {
    const httpRequest = http.createHttp();
    const token = AppStorage.get<string>('token');

    const header: Record<string, string> = {
      'Content-Type': 'application/json',
      'Authorization': token ? `Bearer ${token}` : ''
    };

    try {
      const response = await httpRequest.request(BASE_URL + url, {
        method: method,
        header: header,
        extraData: data, // ArkTS 会自动序列化 Object
        expectDataType: http.HttpDataType.STRING, // 显式指定返回字符串
        readTimeout: 10000,
        connectTimeout: 10000
      });

      if (response.responseCode === 200) {
        // 严格类型转换
        const resultStr = response.result as string;
        // 先解析为 BaseResponse 结构
        const baseRes = JSON.parse(resultStr) as BaseResponse<T>;

        if (baseRes.code === 200) {
          // 这里的 data 可能是 null，断言为 T
          return baseRes.data as T;
        } else {
          // 业务错误抛出
          return Promise.reject(new Error(baseRes.msg));
        }
      } else if (response.responseCode === 401) {
        // Token 失效
        UserStore.setToken('');
        return Promise.reject(new Error('登录已过期'));
      } else {
        return Promise.reject(new Error(`HTTP Error: ${response.responseCode}`));
      }
    } catch (err) {
      // 统一错误处理
      const error = err as BusinessError;
      console.error(`Request Failed: ${error.message}`);
      return Promise.reject(error);
    } finally {
      httpRequest.destroy();
    }
  }

  static get<T>(url: string): Promise<T> {
    return HttpUtil.request<T>(url, http.RequestMethod.GET);
  }

  static post<T>(url: string, data: Object): Promise<T> {
    return HttpUtil.request<T>(url, http.RequestMethod.POST, data);
  }
}