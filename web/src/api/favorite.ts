import { del, get, post } from './http'
import type {
  BrowseRecordResult,
  FavoriteIdsResult,
  FavoriteStatus,
  PageResult,
  RemoveResult,
  RoomCard
} from './types'

export async function fetchFavoriteIds(): Promise<string[]> {
  const result = await get<FavoriteIdsResult>('/auth/house/favorite/ids')
  return result.ids
}

export function toggleFavorite(houseId: string): Promise<FavoriteStatus> {
  return post<FavoriteStatus>('/auth/house/favorite', { houseId })
}

export function fetchFavorites(page: number, limit: number): Promise<PageResult<RoomCard>> {
  return get<PageResult<RoomCard>>('/auth/house/favorites', { page, limit })
}

export function removeFavorite(houseId: string): Promise<RemoveResult> {
  return del<RemoveResult>(`/auth/house/favorite/${houseId}`)
}

export function recordBrowse(houseId: string): Promise<BrowseRecordResult> {
  return post<BrowseRecordResult>('/auth/house/browseHistory', { houseId })
}

export function fetchBrowseHistory(page: number, limit: number): Promise<PageResult<RoomCard>> {
  return get<PageResult<RoomCard>>('/auth/house/browseHistory', { page, limit })
}
