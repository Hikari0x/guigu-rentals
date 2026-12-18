import { Http, QueryBuilder } from '../common/Http';
import { PageResult, RoomCard, RoomDetail, MyHouseRecord, DelistResult } from '../models/ApiTypes';

export interface HouseFilter {
  page: number;
  limit: number;
  keyword?: string;
  provinceCode?: string;
  cityCode?: string;
  districtCode?: string;
  minRent?: number;
  maxRent?: number;
  paymentType?: string;
  orderBy?: string;
  orderType?: string;
}

export interface PublishHouseForm {
  houseTitle: string;
  address: string;
  rentArea: string;
  areaValue: number;
  rentPrice: number;
  provinceCode: string;
  cityCode: string;
  districtCode: string;
  paymentType: string;
  tags: string[];
  housePicture: string[];
}

export class HouseApi {
  static search(filter: HouseFilter): Promise<PageResult<RoomCard>> {
    const q = new QueryBuilder()
      .add('page', filter.page)
      .add('limit', filter.limit)
      .add('keyword', filter.keyword)
      .add('provinceCode', filter.provinceCode)
      .add('cityCode', filter.cityCode)
      .add('districtCode', filter.districtCode)
      .add('minRent', filter.minRent)
      .add('maxRent', filter.maxRent)
      .add('paymentType', filter.paymentType)
      .add('orderBy', filter.orderBy)
      .add('orderType', filter.orderType)
      .build();
    return Http.get<PageResult<RoomCard>>('/house/search', q);
  }

  static detail(id: string): Promise<RoomDetail> {
    const q = new QueryBuilder().add('id', id).build();
    return Http.get<RoomDetail>('/house/detail', q);
  }

  static publish(form: PublishHouseForm): Promise<RoomCard> {
    return Http.post<RoomCard>('/auth/house/publish', form);
  }

  static update(houseId: string, form: PublishHouseForm): Promise<RoomCard> {
    const body: UpdateBody = {
      houseId: houseId,
      houseTitle: form.houseTitle,
      address: form.address,
      rentArea: form.rentArea,
      areaValue: form.areaValue,
      rentPrice: form.rentPrice,
      provinceCode: form.provinceCode,
      cityCode: form.cityCode,
      districtCode: form.districtCode,
      paymentType: form.paymentType,
      tags: form.tags,
      housePicture: form.housePicture
    };
    return Http.put<RoomCard>('/auth/house/update', body);
  }

  static delist(houseId: string): Promise<DelistResult> {
    const q = new QueryBuilder().add('id', houseId).build();
    return Http.delete<DelistResult>('/auth/house/delist', q);
  }

  static myHouses(page: number, limit: number): Promise<PageResult<MyHouseRecord>> {
    const q = new QueryBuilder().add('page', page).add('limit', limit).build();
    return Http.get<PageResult<MyHouseRecord>>('/auth/house/my', q);
  }
}

interface UpdateBody extends PublishHouseForm {
  houseId: string;
}
