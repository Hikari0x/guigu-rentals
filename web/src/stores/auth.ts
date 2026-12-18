import { computed, ref } from 'vue'
import { defineStore } from 'pinia'
import { setAuthToken } from '@/api/authToken'
import * as userApi from '@/api/user'
import type { UserInfo } from '@/api/types'

const TOKEN_KEY = 'sgzf_token'
const USER_KEY = 'sgzf_user'

function readUser(): UserInfo | null {
  const raw = localStorage.getItem(USER_KEY)
  if (!raw) {
    return null
  }
  try {
    return JSON.parse(raw) as UserInfo
  } catch {
    return null
  }
}

export const useAuthStore = defineStore('auth', () => {
  const token = ref(localStorage.getItem(TOKEN_KEY) ?? '')
  const user = ref<UserInfo | null>(readUser())
  const isLoggedIn = computed(() => token.value !== '')
  const nickname = computed(() => user.value?.nickname || '用户')

  setAuthToken(token.value)

  function persistToken(value: string): void {
    token.value = value
    setAuthToken(value)
    if (value) {
      localStorage.setItem(TOKEN_KEY, value)
    } else {
      localStorage.removeItem(TOKEN_KEY)
    }
  }

  function setUser(value: UserInfo | null): void {
    user.value = value
    if (value) {
      localStorage.setItem(USER_KEY, JSON.stringify(value))
    } else {
      localStorage.removeItem(USER_KEY)
    }
  }

  async function login(phone: string, code: string): Promise<void> {
    const result = await userApi.login(phone, code)
    persistToken(result.token)
    try {
      const info = await userApi.fetchUserInfo()
      setUser(info)
    } catch (error) {
      persistToken('')
      setUser(null)
      throw error
    }
  }

  function logout(): void {
    persistToken('')
    setUser(null)
  }

  return { token, user, isLoggedIn, nickname, login, logout, setUser, persistToken }
})
