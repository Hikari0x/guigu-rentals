export enum ApiErrorKind {
  NETWORK = 'network',
  UNAUTHORIZED = 'unauthorized',
  BUSINESS = 'business',
  SERVER = 'server'
}

export class ApiError extends Error {
  readonly kind: ApiErrorKind;
  readonly status: number;

  constructor(kind: ApiErrorKind, status: number, message: string) {
    super(message);
    this.name = 'ApiError';
    this.kind = kind;
    this.status = status;
  }
}
