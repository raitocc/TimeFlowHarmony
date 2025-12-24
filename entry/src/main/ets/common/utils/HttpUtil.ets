import http from '@ohos.net.http';
import { UserStore } from './UserStore';
import { BaseResponse } from '../model/ResponseModel'; // 导入刚才定义的接口
import { BusinessError } from '@kit.BasicServicesKit'; // 引入标准错误类型

const BASE_URL = "http://10.138.25.88:8080";

export class HttpUtil {
  // 保存 UIContext 用于弹窗
  private static uiContext: UIContext | null = null;

  // 初始化方法：传入 windowStage 或 UIContext
  static init(context: UIContext) {
    HttpUtil.uiContext = context;
  }

  // 封装 Toast，统一判空处理
  private static showToast(message: string) {
    if (HttpUtil.uiContext) {
      try {
        HttpUtil.uiContext.getPromptAction().showToast({
          message: message,
          duration: 2000
        });
      } catch (error) {
        console.error('Toast error', JSON.stringify(error));
      }
    } else {
      console.warn('HttpUtil.uiContext is null, cannot show toast:', message);
    }
  }

  /**
   * 通用请求方法 (支持泛型 T)
   * @param url 接口地址
   * @param method 请求方法
   * @param data 提交的数据 (Record<string, Object> 替代 object)
   */
  static async request<T>(url: string, method: http.RequestMethod, data?: Record<string, Object>): Promise<T> {
    let httpRequest = http.createHttp();

    // 获取 Token
    let token = AppStorage.Get<string>('token');

    // 严格模式下 Header 类型需明确
    let header: Record<string, string> = {
      'Content-Type': 'application/json',
      'Authorization': token ? `Bearer ${token}` : ''
    };

    try {
      console.info(`🌐 Request: ${url}`);

      let response = await httpRequest.request(BASE_URL + url, {
        method: method,
        header: header,
        // 显式转换 data 为 string，防止类型推断错误
        extraData: data,
        readTimeout: 10000,
        connectTimeout: 10000
      });

      // 严格模式下的 JSON 解析
      if (response.responseCode === 200) {
        // 1. 这里的 result 类型是 string | Object | ArrayBuffer
        // 我们需要先断言它是 string，然后再 JSON.parse
        let resultStr = response.result as string;

        // 2. 将解析后的对象断言为 BaseResponse 接口
        let resData = JSON.parse(resultStr) as BaseResponse;

        if (resData.code === 200) {
          // 3. 将 data 断言为泛型 T 返回
          return resData.data as T;
        } else {
          HttpUtil.showToast(resData.msg);
          return Promise.reject(new Error(resData.msg));
        }
      } else if (response.responseCode === 401) {
        HttpUtil.showToast('登录已过期，请重新登录');
        UserStore.setToken("");
        return Promise.reject(new Error('Unauthorized'));
      } else {
        HttpUtil.showToast(`服务异常: ${response.responseCode}`);
        return Promise.reject(new Error(`Http Error: ${response.responseCode}`));
      }
    } catch (err) {
      // 捕获 BusinessError 或 Error
      let errorMsg = '网络连接失败';
      if (err instanceof Error) {
        errorMsg = err.message;
      }
      console.error(`❌ Network Error: ${JSON.stringify(err)}`);
      HttpUtil.showToast(errorMsg);
      return Promise.reject(err);
    } finally {
      httpRequest.destroy();
    }
  }

  // 快捷方法
  static get<T>(url: string): Promise<T> {
    return HttpUtil.request<T>(url, http.RequestMethod.GET);
  }

  static post<T>(url: string, data: Record<string, Object>): Promise<T> {
    return HttpUtil.request<T>(url, http.RequestMethod.POST, data);
  }
}