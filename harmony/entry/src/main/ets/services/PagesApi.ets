import { Http } from '../common/Http';
import { HomeData, ServiceData, DiscoverData } from '../models/ApiTypes';

export class PagesApi {
  static homeInfo(): Promise<HomeData> {
    return Http.get<HomeData>('/home/info');
  }

  static serviceInfo(): Promise<ServiceData> {
    return Http.get<ServiceData>('/service/info');
  }

  static discoverInfo(): Promise<DiscoverData> {
    return Http.get<DiscoverData>('/discover/info');
  }
}
