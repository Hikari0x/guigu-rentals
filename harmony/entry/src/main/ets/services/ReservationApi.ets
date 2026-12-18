import { Http } from '../common/Http';
import { ReservationItem, BookResult, ReservationStatusResult } from '../models/ApiTypes';

interface BookBody {
  name: string;
  date: string;
  houseId: string;
  phone: string;
  comment: string;
}

interface StatusBody {
  id: number;
  status: string;
}

export class ReservationApi {
  static history(): Promise<ReservationItem[]> {
    return Http.get<ReservationItem[]>('/auth/house/history');
  }

  static book(houseId: string, date: string, comment: string): Promise<BookResult> {
    const body: BookBody = { name: '', date: date, houseId: houseId, phone: '', comment: comment };
    return Http.post<BookResult>('/auth/house/reservation', body);
  }

  static updateStatus(id: number, status: string): Promise<ReservationStatusResult> {
    const body: StatusBody = { id: id, status: status };
    return Http.put<ReservationStatusResult>('/auth/house/reservation/status', body);
  }
}
