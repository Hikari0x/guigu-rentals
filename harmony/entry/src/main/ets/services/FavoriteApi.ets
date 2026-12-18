import { Http, QueryBuilder } from '../common/Http';
import {
  PageResult, RoomCard, FavoriteStatus, FavoriteIdsResult, RemoveResult, BrowseRecordResult
} from '../models/ApiTypes';

interface HouseIdBody {
  houseId: string;
}

export class FavoriteApi {
  static toggle(houseId: string): Promise<FavoriteStatus> {
    const body: HouseIdBody = { houseId: houseId };
    return Http.post<FavoriteStatus>('/auth/house/favorite', body);
  }

  static ids(): Promise<string[]> {
    return Http.get<FavoriteIdsResult>('/auth/house/favorite/ids')
      .then((res: FavoriteIdsResult): string[] => res.ids);
  }

  static favorites(page: number, limit: number): Promise<PageResult<RoomCard>> {
    const q = new QueryBuilder().add('page', page).add('limit', limit).build();
    return Http.get<PageResult<RoomCard>>('/auth/house/favorites', q);
  }

  static remove(houseId: string): Promise<RemoveResult> {
    return Http.delete<RemoveResult>(`/auth/house/favorite/${houseId}`);
  }

  static recordBrowse(houseId: string): Promise<BrowseRecordResult> {
    const body: HouseIdBody = { houseId: houseId };
    return Http.post<BrowseRecordResult>('/auth/house/browseHistory', body);
  }

  static browseHistory(page: number, limit: number): Promise<PageResult<RoomCard>> {
    const q = new QueryBuilder().add('page', page).add('limit', limit).build();
    return Http.get<PageResult<RoomCard>>('/auth/house/browseHistory', q);
  }
}
