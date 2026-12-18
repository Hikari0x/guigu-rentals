import { computed, ref, type Ref } from 'vue'
import type { PageResult } from '@/api/types'

export type PageFetcher<T> = (page: number, limit: number) => Promise<PageResult<T>>

export function usePagedList<T>(fetcher: PageFetcher<T>, limit = 12) {
  const items = ref<T[]>([]) as Ref<T[]>
  const total = ref(0)
  const page = ref(1)
  const loading = ref(false)
  const loadingMore = ref(false)
  const error = ref('')
  const hasMore = computed(() => items.value.length < total.value)
  const isEmpty = computed(() => !loading.value && !error.value && items.value.length === 0)

  async function reload(): Promise<void> {
    page.value = 1
    loading.value = true
    error.value = ''
    try {
      const result = await fetcher(1, limit)
      items.value = result.records
      total.value = result.total
    } catch (e) {
      error.value = e instanceof Error ? e.message : '加载失败'
    } finally {
      loading.value = false
    }
  }

  async function loadMore(): Promise<void> {
    if (loading.value || loadingMore.value || !hasMore.value) {
      return
    }
    loadingMore.value = true
    const nextPage = page.value + 1
    try {
      const result = await fetcher(nextPage, limit)
      items.value = [...items.value, ...result.records]
      page.value = nextPage
      total.value = result.total
    } catch (e) {
      error.value = e instanceof Error ? e.message : '加载失败'
    } finally {
      loadingMore.value = false
    }
  }

  function removeBy(predicate: (item: T) => boolean): void {
    items.value = items.value.filter((item) => !predicate(item))
    total.value = Math.max(0, total.value - 1)
  }

  return { items, total, page, loading, loadingMore, error, hasMore, isEmpty, reload, loadMore, removeBy }
}
