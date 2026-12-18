<script setup lang="ts">
import { onMounted } from 'vue'
import { fetchBrowseHistory } from '@/api/favorite'
import type { RoomCard } from '@/api/types'
import { usePagedList } from '@/composables/usePagedList'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import LoadMore from '@/components/LoadMore.vue'
import RoomCardView from '@/components/RoomCard.vue'

const list = usePagedList<RoomCard>(fetchBrowseHistory, 12)

onMounted(() => {
  void list.reload()
})
</script>

<template>
  <div>
    <h1 class="page-title">浏览历史</h1>
    <p class="page-subtitle">最近看过的房源，最多保留 100 条</p>

    <div v-if="list.loading.value" class="page-loading">
      <span class="spinner"></span>
      加载中...
    </div>

    <ErrorState v-else-if="list.error.value" :message="list.error.value" @retry="list.reload()" />

    <EmptyState
      v-else-if="list.items.value.length === 0"
      title="暂无浏览记录"
      description="浏览过的房源会出现在这里"
    >
      <RouterLink to="/find" class="btn btn--primary btn--sm">去逛逛</RouterLink>
    </EmptyState>

    <template v-else>
      <div class="grid">
        <RoomCardView v-for="card in list.items.value" :key="card.id" :card="card" />
      </div>
      <LoadMore :loading="list.loadingMore.value" :has-more="list.hasMore.value" />
    </template>
  </div>
</template>
