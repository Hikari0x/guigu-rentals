import { get } from './http'
import type { City, District, Province } from './types'

export function fetchProvinces(): Promise<Province[]> {
  return get<Province[]>('/province')
}

export function fetchCities(provinceCode: string): Promise<City[]> {
  return get<City[]>('/city', { provinceCode })
}

export function fetchDistricts(cityCode: string): Promise<District[]> {
  return get<District[]>('/area', { cityCode })
}
