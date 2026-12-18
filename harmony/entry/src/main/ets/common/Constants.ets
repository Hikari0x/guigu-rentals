export class AppConfig {
  static readonly BASE_URL: string = 'http://127.0.0.1:6060';
  static readonly BASE_URL_KEY: string = 'apiBaseUrl';
  static readonly TOKEN_KEY: string = 'token';
  static readonly TOKEN_STORE_KEY: string = 'tokenPersisted';
  static readonly USER_KEY: string = 'userInfo';
  static readonly USER_JSON_KEY: string = 'userInfoJson';
  static readonly AUTH_EXPIRED_KEY: string = 'authExpiredAt';
  static readonly PRIMARY: string = '#25b79a';
  static readonly PRIMARY_LIGHT: string = '#e6f7f2';
  static readonly WARN: string = '#ff9900';
  static readonly TEXT_MAIN: string = '#333333';
  static readonly TEXT_SUB: string = '#999999';
  static readonly BG_PAGE: string = '#f5f6f7';

  static baseUrl(): string {
    const override = AppStorage.get<string>(AppConfig.BASE_URL_KEY);
    return override !== undefined && override !== '' ? override : AppConfig.BASE_URL;
  }

  static asset(u: string): string {
    if (u.startsWith('http')) {
      return u;
    }
    if (u.startsWith('/static')) {
      return AppConfig.baseUrl() + u;
    }
    return u;
  }
}
