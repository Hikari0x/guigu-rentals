import { AppConfig } from './Constants';
import { UserInfo } from '../models/ApiTypes';

function emptyUser(): UserInfo {
  return { id: 0, nickname: '', avatar: '' };
}

export class Session {
  private static inited: boolean = false;

  static init(): void {
    if (Session.inited) {
      return;
    }
    Session.inited = true;
    PersistentStorage.persistProp<string>(AppConfig.TOKEN_STORE_KEY, '');
    PersistentStorage.persistProp<string>(AppConfig.USER_JSON_KEY, '');
    const savedToken = AppStorage.get<string>(AppConfig.TOKEN_STORE_KEY) ?? '';
    AppStorage.setOrCreate<string>(AppConfig.TOKEN_KEY, savedToken);
    if (savedToken === '') {
      AppStorage.setOrCreate<UserInfo>(AppConfig.USER_KEY, emptyUser());
      return;
    }
    const json = AppStorage.get<string>(AppConfig.USER_JSON_KEY) ?? '';
    if (json === '') {
      return;
    }
    try {
      const user = JSON.parse(json) as UserInfo;
      AppStorage.setOrCreate<UserInfo>(AppConfig.USER_KEY, user);
    } catch (error) {
      Session.clear(false);
    }
  }

  static token(): string {
    const token = AppStorage.get<string>(AppConfig.TOKEN_KEY);
    return token ?? '';
  }

  static isLoggedIn(): boolean {
    return Session.token() !== '';
  }

  static setToken(token: string): void {
    AppStorage.setOrCreate<string>(AppConfig.TOKEN_KEY, token);
    AppStorage.setOrCreate<string>(AppConfig.TOKEN_STORE_KEY, token);
  }

  static setUser(user: UserInfo): void {
    AppStorage.setOrCreate<UserInfo>(AppConfig.USER_KEY, user);
    AppStorage.setOrCreate<string>(AppConfig.USER_JSON_KEY, JSON.stringify(user));
  }

  static setLogin(token: string, user: UserInfo): void {
    Session.setToken(token);
    Session.setUser(user);
  }

  static clear(expired: boolean): void {
    AppStorage.setOrCreate<string>(AppConfig.TOKEN_KEY, '');
    AppStorage.setOrCreate<string>(AppConfig.TOKEN_STORE_KEY, '');
    AppStorage.setOrCreate<string>(AppConfig.USER_JSON_KEY, '');
    AppStorage.setOrCreate<UserInfo>(AppConfig.USER_KEY, emptyUser());
    if (expired) {
      const count = AppStorage.get<number>(AppConfig.AUTH_EXPIRED_KEY) ?? 0;
      AppStorage.setOrCreate<number>(AppConfig.AUTH_EXPIRED_KEY, count + 1);
    }
  }
}
