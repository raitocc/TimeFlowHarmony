/**
 * 统一后端返回结构 (对应 Java Result<T>)
 */
export interface BaseResponse<T> {
  code: number;
  msg: string;
  data: T | null; // 使用泛型 T，拒绝 any
}

/**
 * 登录成功返回的数据
 */
export interface LoginData {
  token: string;
  nickname: string;
  id: string;
  email: string;
}

/**
 * 提交给后端的登录表单
 */
export interface LoginForm {
  email?: string;
  password?: string;
}

/**
 * 注册表单 (新增)
 */
export interface RegisterForm {
  email?: string;
  password?: string;
  nickname?: string;
}