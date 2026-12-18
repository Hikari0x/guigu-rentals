import { get, post, put } from './http'
import type { TokenResult, UserInfo } from './types'

export function sendSmsCode(phone: string): Promise<string> {
  return post<string>('/sendSMSCode', { phone })
}

export function login(phone: string, code: string): Promise<TokenResult> {
  return post<TokenResult>('/login', { phone, code })
}

export function fetchUserInfo(): Promise<UserInfo> {
  return get<UserInfo>('/auth/user/userInfo')
}

export function updateUserInfo(nickname: string, avatar: string): Promise<UserInfo> {
  return put<UserInfo>('/auth/user/userInfo', { nickname, avatar })
}
