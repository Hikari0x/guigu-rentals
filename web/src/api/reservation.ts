import { get, post, put } from './http'
import type { BookResult, ReservationItem, ReservationStatusResult } from './types'

export function fetchReservations(): Promise<ReservationItem[]> {
  return get<ReservationItem[]>('/auth/house/history')
}

export function bookHouse(houseId: string, date: string, comment: string): Promise<BookResult> {
  return post<BookResult>('/auth/house/reservation', {
    name: '',
    date,
    houseId,
    phone: '',
    comment
  })
}

export function updateReservationStatus(id: number, status: string): Promise<ReservationStatusResult> {
  return put<ReservationStatusResult>('/auth/house/reservation/status', { id, status })
}
