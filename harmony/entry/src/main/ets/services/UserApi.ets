import { Http } from '../common/Http';
import { UserInfo, TokenResult } from '../models/ApiTypes';

interface PhoneBody {
  phone: string;
}

interface LoginBody {
  phone: string;
  code: string;
}

interface ProfileBody {
  nickname: string;
  avatar: string;
}

export class UserApi {
  static sendSmsCode(phone: string): Promise<string> {
    const body: PhoneBody = { phone: phone };
    return Http.post<string>('/sendSMSCode', body);
  }

  static login(phone: string, code: string): Promise<TokenResult> {
    const body: LoginBody = { phone: phone, code: code };
    return Http.post<TokenResult>('/login', body);
  }

  static getUserInfo(): Promise<UserInfo> {
    return Http.get<UserInfo>('/auth/user/userInfo');
  }

  static updateUserInfo(nickname: string, avatar: string): Promise<UserInfo> {
    const body: ProfileBody = { nickname: nickname, avatar: avatar };
    return Http.put<UserInfo>('/auth/user/userInfo', body);
  }
}
