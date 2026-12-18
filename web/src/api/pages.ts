import { get } from './http'
import type { HomeData } from './types'

export function fetchHomeInfo(): Promise<HomeData> {
  return get<HomeData>('/home/info')
}
