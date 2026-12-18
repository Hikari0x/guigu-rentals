import { reactive } from 'vue'

export type ToastType = 'info' | 'success' | 'error'

export interface ToastItem {
  id: number
  message: string
  type: ToastType
}

const state = reactive<{ items: ToastItem[] }>({ items: [] })
let seq = 0

export function toast(message: string, type: ToastType = 'info'): void {
  const id = ++seq
  state.items.push({ id, message, type })
  window.setTimeout(() => {
    const index = state.items.findIndex((item) => item.id === id)
    if (index >= 0) {
      state.items.splice(index, 1)
    }
  }, 2600)
}

export function useToastState() {
  return state
}
