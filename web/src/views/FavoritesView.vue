<script setup lang="ts">
import { onMounted } from 'vue'
import { fetchFavorites, removeFavorite } from '@/api/favorite'
import type { RoomCard } from '@/api/types'
import { usePagedList } from '@/composables/usePagedList'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import LoadMore from '@/components/LoadMore.vue'
import RoomCardView from '@/components/RoomCard.vue'
import { toast } from '@/lib/toast'
import { useFavoritesStore } from '@/stores/favorites'

const favorites = useFavoritesStore()
const list = usePagedList<RoomCard>(fetchFavorites, 12)

async function remove(card: RoomCard): Promise<void> {
  try {
    await removeFavorite(card.id)
    favorites.mark(card.id, false)
    list.removeBy((item) => item.id === card.id)
    toast('已取消收藏', 'success')
  } catch (e) {
    toast(e instanceof Error ? e.message : '操作失败', 'error')
  }
}

onMounted(() => {
  void list.reload()
})
</script>

<template>
  <div>
    <h1 class="page-title">我的收藏</h1>
    <p class="page-subtitle">共 {{ list.total.value }} 套心仪房源</p>

    <div v-if="list.loading.value" class="page-loading">
      <span class="spinner"></span>
      加载中...
    </div>

    <ErrorState v-else-if="list.error.value" :message="list.error.value" @retry="list.reload()" />

    <EmptyState
      v-else-if="list.items.value.length === 0"
      title="暂无收藏房源"
      description="去「找房」看看，收藏感兴趣的房源吧"
    >
      <RouterLink to="/find" class="btn btn--primary btn--sm">去找房</RouterLink>
    </EmptyState>

    <template v-else>
      <div class="grid">
        <div v-for="card in list.items.value" :key="card.id" class="fav-item">
          <RoomCardView :card="card" />
          <button type="button" class="fav-item__remove" @click="remove(card)">取消收藏</button>
        </div>
      </div>
      <LoadMore :loading="list.loadingMore.value" :has-more="list.hasMore.value" />
    </template>
  </div>
</template>

<style scoped>
.fav-item {
  position: relative;
}

.fav-item__remove {
  position: absolute;
  top: 10px;
  right: 10px;
  z-index: 2;
  border: none;
  border-radius: 999px;
  padding: 4px 10px;
  background: rgba(0, 0, 0, 0.55);
  color: #fff;
  font-size: 12px;
  cursor: pointer;
  backdrop-filter: blur(4px);
}

.fav-item__remove:hover {
  background: var(--danger);
}
</style>
