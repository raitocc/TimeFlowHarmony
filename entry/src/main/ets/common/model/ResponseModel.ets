/**
 * 统一后端返回格式接口
 * 对应 Java 的 Result<T>
 */
export interface BaseResponse {
  code: number;
  msg: string;
  // 在 ArkTS 中，如果不知道具体类型，建议用 Object 或 null，严禁 use any
  // 这里暂时用 Object，具体业务中再断言
  data: Object | null;
}

/**
 * 登录成功返回的数据结构
 */
export interface LoginData {
  token: string;
  nickname: string;
  id: string;
  email: string;
}