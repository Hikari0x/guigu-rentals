let currentToken = ''

export function setAuthToken(token: string): void {
  currentToken = token
}

export function getAuthToken(): string {
  return currentToken
}
