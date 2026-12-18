import { del, get, post, put } from './http'
import type {
  DelistResult,
  HouseFilter,
  MyHouseRecord,
  PageResult,
  PublishHouseForm,
  RoomCard,
  RoomDetail
} from './types'

export function searchHouses(filter: HouseFilter): Promise<PageResult<RoomCard>> {
  return get<PageResult<RoomCard>>('/house/search', {
    page: filter.page,
    limit: filter.limit,
    keyword: filter.keyword,
    provinceCode: filter.provinceCode,
    cityCode: filter.cityCode,
    districtCode: filter.districtCode,
    minRent: filter.minRent,
    maxRent: filter.maxRent,
    paymentType: filter.paymentType,
    orderBy: filter.orderBy,
    orderType: filter.orderType
  })
}

export function fetchHouseDetail(id: string): Promise<RoomDetail> {
  return get<RoomDetail>('/house/detail', { id })
}

export function publishHouse(form: PublishHouseForm): Promise<RoomCard> {
  return post<RoomCard>('/auth/house/publish', form)
}

export function updateHouse(houseId: string, form: PublishHouseForm): Promise<RoomCard> {
  return put<RoomCard>('/auth/house/update', { houseId, ...form })
}

export function delistHouse(id: string): Promise<DelistResult> {
  return del<DelistResult>('/auth/house/delist', { id })
}

export function fetchMyHouses(page: number, limit: number): Promise<PageResult<MyHouseRecord>> {
  return get<PageResult<MyHouseRecord>>('/auth/house/my', { page, limit })
}
