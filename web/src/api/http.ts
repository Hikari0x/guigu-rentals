import { getAuthToken } from './authToken'
import type { ApiResponse } from './types'

export const API_BASE_URL: string =
  (import.meta.env.VITE_API_BASE as string | undefined) ?? 'http://127.0.0.1:6060'

export type ApiErrorKind = 'network' | 'unauthorized' | 'business' | 'server'

export class ApiError extends Error {
  readonly kind: ApiErrorKind
  readonly status: number

  constructor(kind: ApiErrorKind, status: number, message: string) {
    super(message)
    this.name = 'ApiError'
    this.kind = kind
    this.status = status
  }
}

export type QueryValue = string | number | boolean | undefined | null

export interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'DELETE'
  query?: Record<string, QueryValue>
  body?: unknown
}

export function assetUrl(path: string): string {
  if (!path) {
    return ''
  }
  if (path.startsWith('http')) {
    return path
  }
  if (path.startsWith('/static')) {
    return `${API_BASE_URL}${path}`
  }
  return path
}

function buildUrl(path: string, query?: Record<string, QueryValue>): string {
  const url = new URL(`${API_BASE_URL}${path}`)
  if (query) {
    Object.entries(query).forEach(([key, value]) => {
      if (value !== undefined && value !== null && value !== '') {
        url.searchParams.set(key, String(value))
      }
    })
  }
  return url.toString()
}

async function parseBody<T>(response: Response): Promise<ApiResponse<T> | null> {
  const text = await response.text()
  if (!text) {
    return null
  }
  try {
    return JSON.parse(text) as ApiResponse<T>
  } catch {
    return null
  }
}

export async function request<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const headers: Record<string, string> = {
    Accept: 'application/json'
  }
  const token = getAuthToken()
  if (token) {
    headers.token = token
  }
  if (options.body !== undefined) {
    headers['Content-Type'] = 'application/json'
  }

  let response: Response
  try {
    response = await fetch(buildUrl(path, options.query), {
      method: options.method ?? 'GET',
      headers,
      body: options.body !== undefined ? JSON.stringify(options.body) : undefined
    })
  } catch {
    throw new ApiError('network', 0, '网络异常，请检查网络连接')
  }

  const payload = await parseBody<T>(response)
  if (response.status === 401) {
    window.dispatchEvent(new CustomEvent('app:unauthorized'))
    throw new ApiError('unauthorized', 401, payload?.message || '登录已过期，请重新登录')
  }
  if (!response.ok) {
    const kind: ApiErrorKind = response.status >= 500 ? 'server' : 'business'
    throw new ApiError(kind, response.status, payload?.message || `请求失败(${response.status})`)
  }
  if (!payload) {
    throw new ApiError('server', response.status, '数据解析失败，请稍后重试')
  }
  if (!payload.ok) {
    throw new ApiError('business', payload.code, payload.message || '请求失败')
  }
  return payload.data
}

export function get<T>(path: string, query?: Record<string, QueryValue>): Promise<T> {
  return request<T>(path, { query })
}

export function post<T>(path: string, body?: unknown): Promise<T> {
  return request<T>(path, { method: 'POST', body })
}

export function put<T>(path: string, body?: unknown): Promise<T> {
  return request<T>(path, { method: 'PUT', body })
}

export function del<T>(path: string, query?: Record<string, QueryValue>): Promise<T> {
  return request<T>(path, { method: 'DELETE', query })
}
