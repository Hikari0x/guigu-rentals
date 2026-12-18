import { ref } from 'vue'
import { defineStore } from 'pinia'
import * as favoriteApi from '@/api/favorite'
import { useAuthStore } from './auth'

export const useFavoritesStore = defineStore('favorites', () => {
  const ids = ref<Set<string>>(new Set())
  const loaded = ref(false)
  const loading = ref(false)

  async function ensureLoaded(): Promise<void> {
    const auth = useAuthStore()
    if (!auth.isLoggedIn) {
      clear()
      return
    }
    if (loaded.value || loading.value) {
      return
    }
    loading.value = true
    try {
      const list = await favoriteApi.fetchFavoriteIds()
      ids.value = new Set(list)
      loaded.value = true
    } finally {
      loading.value = false
    }
  }

  async function reload(): Promise<void> {
    clear()
    await ensureLoaded()
  }

  function has(houseId: string): boolean {
    return ids.value.has(houseId)
  }

  function mark(houseId: string, favorited: boolean): void {
    const next = new Set(ids.value)
    if (favorited) {
      next.add(houseId)
    } else {
      next.delete(houseId)
    }
    ids.value = next
  }

  function clear(): void {
    ids.value = new Set()
    loaded.value = false
  }

  return { ids, loaded, loading, ensureLoaded, reload, has, mark, clear }
})
