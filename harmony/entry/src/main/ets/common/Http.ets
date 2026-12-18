import { http } from '@kit.NetworkKit';
import { AppConfig } from './Constants';
import { Session } from './Session';
import { ApiError, ApiErrorKind } from './ApiError';
import { ApiResponse, ApiErrorBody } from '../models/ApiTypes';

export class Http {
  private static errorMessage(text: string, status: number): string {
    try {
      const errBody = JSON.parse(text) as ApiErrorBody;
      if (errBody.message !== undefined && errBody.message !== '') {
        return errBody.message;
      }
    } catch (error) {
    }
    return `请求失败(${status})`;
  }

  private static async request<T>(method: http.RequestMethod, path: string, query: string,
    body?: Object): Promise<T> {
    const client = http.createHttp();
    try {
      const header: Record<string, string> = {
        'Content-Type': 'application/json',
        'Accept': 'application/json'
      };
      const token = Session.token();
      if (token !== '') {
        header['token'] = token;
      }
      const options: http.HttpRequestOptions = {
        method: method,
        header: header,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 10000,
        readTimeout: 15000
      };
      if (body !== undefined) {
        options.extraData = JSON.stringify(body);
      }
      const resp = await client.request(AppConfig.baseUrl() + path + query, options);
      const status = resp.responseCode;
      const text = typeof resp.result === 'string' ? resp.result : JSON.stringify(resp.result);
      if (status === 401) {
        Session.clear(true);
        throw new ApiError(ApiErrorKind.UNAUTHORIZED, status, '登录已过期，请重新登录');
      }
      if (status < 200 || status >= 300) {
        if (status >= 500) {
          throw new ApiError(ApiErrorKind.SERVER, status, '服务器开小差了，请稍后重试');
        }
        throw new ApiError(ApiErrorKind.BUSINESS, status, Http.errorMessage(text, status));
      }
      let parsed: ApiResponse<T>;
      try {
        parsed = JSON.parse(text) as ApiResponse<T>;
      } catch (error) {
        throw new ApiError(ApiErrorKind.SERVER, status, '数据解析失败，请稍后重试');
      }
      if (!parsed.ok) {
        const message = parsed.message !== undefined && parsed.message !== '' ? parsed.message : '请求失败';
        throw new ApiError(ApiErrorKind.BUSINESS, parsed.code, message);
      }
      return parsed.data;
    } catch (error) {
      if (error instanceof ApiError) {
        throw error;
      }
      throw new ApiError(ApiErrorKind.NETWORK, 0, '网络异常，请检查网络连接');
    } finally {
      client.destroy();
    }
  }

  static get<T>(path: string, query: string = ''): Promise<T> {
    return Http.request<T>(http.RequestMethod.GET, path, query);
  }

  static post<T>(path: string, body?: Object): Promise<T> {
    return Http.request<T>(http.RequestMethod.POST, path, '', body);
  }

  static put<T>(path: string, body?: Object): Promise<T> {
    return Http.request<T>(http.RequestMethod.PUT, path, '', body);
  }

  static delete<T>(path: string, query: string = ''): Promise<T> {
    return Http.request<T>(http.RequestMethod.DELETE, path, query);
  }
}

export class QueryBuilder {
  private parts: string[] = [];

  add(key: string, val: string | number | undefined | null): QueryBuilder {
    if (val !== undefined && val !== null && `${val}` !== '') {
      this.parts.push(`${key}=${encodeURIComponent(`${val}`)}`);
    }
    return this;
  }

  build(): string {
    if (this.parts.length === 0) {
      return '';
    }
    return '?' + this.parts.join('&');
  }
}
