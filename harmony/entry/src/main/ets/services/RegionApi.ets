import { Http, QueryBuilder } from '../common/Http';
import { Province, City, District } from '../models/ApiTypes';

export class RegionApi {
  static provinces(): Promise<Province[]> {
    return Http.get<Province[]>('/province');
  }

  static cities(provinceCode: string): Promise<City[]> {
    const q = new QueryBuilder().add('provinceCode', provinceCode).build();
    return Http.get<City[]>('/city', q);
  }

  static districts(cityCode: string): Promise<District[]> {
    const q = new QueryBuilder().add('cityCode', cityCode).build();
    return Http.get<District[]>('/area', q);
  }
}
