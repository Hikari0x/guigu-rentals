<script setup lang="ts">
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { assetUrl } from '@/api/http'
import { delistHouse, fetchMyHouses } from '@/api/house'
import type { MyHouseRecord } from '@/api/types'
import { usePagedList } from '@/composables/usePagedList'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import LoadMore from '@/components/LoadMore.vue'
import { toast } from '@/lib/toast'

const router = useRouter()
const list = usePagedList<MyHouseRecord>(fetchMyHouses, 10)

function statusText(status: string): string {
  if (status === 'onsale') {
    return '出租中'
  }
  if (status === 'off') {
    return '已下架'
  }
  return status
}

function edit(record: MyHouseRecord): void {
  void router.push({ name: 'publish', query: { id: record.id } })
}

async function delist(record: MyHouseRecord): Promise<void> {
  if (!window.confirm(`确定下架「${record.houseTitle}」吗？`)) {
    return
  }
  try {
    await delistHouse(record.id)
    toast('已下架', 'success')
    await list.reload()
  } catch (e) {
    toast(e instanceof Error ? e.message : '下架失败', 'error')
  }
}

onMounted(() => {
  void list.reload()
})
</script>

<template>
  <div>
    <div class="toolbar my-houses__head">
      <div>
        <h1 class="page-title">我的发布</h1>
        <p class="page-subtitle">共 {{ list.total.value }} 套房源</p>
      </div>
      <RouterLink to="/publish" class="btn btn--primary btn--sm">+ 发布房源</RouterLink>
    </div>

    <div v-if="list.loading.value" class="page-loading">
      <span class="spinner"></span>
      加载中...
    </div>

    <ErrorState v-else-if="list.error.value" :message="list.error.value" @retry="list.reload()" />

    <EmptyState
      v-else-if="list.items.value.length === 0"
      title="您还没有发布过房源"
      description="成为房东，发布你的第一套房源"
    >
      <RouterLink to="/publish" class="btn btn--primary btn--sm">去发布</RouterLink>
    </EmptyState>

    <div v-else class="my-houses">
      <article v-for="record in list.items.value" :key="record.id" class="my-house card">
        <RouterLink :to="`/house/${record.id}`" class="my-house__main">
          <img
            :src="assetUrl(record.housePicture[0] ?? '')"
            :alt="record.houseTitle"
            loading="lazy"
          />
          <div class="my-house__info">
            <div class="my-house__top">
              <h2 class="my-house__title">{{ record.houseTitle }}</h2>
              <span
                class="badge"
                :class="record.status === 'onsale' ? '' : 'badge--muted'"
              >
                {{ statusText(record.status) }}
              </span>
            </div>
            <p class="my-house__address">{{ record.address }}</p>
            <p class="my-house__meta">{{ record.rentArea }} · {{ record.paymentType }}</p>
            <p class="my-house__price">{{ record.rentPriceListing }}<span>/月</span></p>
          </div>
        </RouterLink>
        <div class="my-house__actions">
          <button type="button" class="btn btn--ghost btn--sm" @click="edit(record)">编辑</button>
          <button
            v-if="record.status === 'onsale'"
            type="button"
            class="btn btn--danger btn--sm"
            @click="delist(record)"
          >
            下架
          </button>
        </div>
      </article>
    </div>

    <LoadMore v-if="list.items.value.length" :loading="list.loadingMore.value" :has-more="list.hasMore.value" />
  </div>
</template>

<style scoped>
.my-houses__head {
  justify-content: space-between;
}

.my-houses {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.my-house {
  padding: 14px;
  display: flex;
  gap: 14px;
  align-items: stretch;
}

.my-house__main {
  display: flex;
  gap: 14px;
  flex: 1;
  min-width: 0;
}

.my-house__main img {
  width: 132px;
  height: 96px;
  object-fit: cover;
  border-radius: var(--radius-sm);
  background: #eef0f2;
  flex-shrink: 0;
}

.my-house__info {
  min-width: 0;
  flex: 1;
}

.my-house__top {
  display: flex;
  align-items: center;
  gap: 10px;
}

.my-house__title {
  font-size: 15px;
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.my-house__address,
.my-house__meta {
  margin-top: 2px;
  font-size: 12px;
  color: var(--text-sub);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.my-house__price {
  margin-top: 8px;
  color: var(--primary);
  font-weight: 700;
  font-size: 17px;
}

.my-house__price span {
  font-size: 11px;
  font-weight: 400;
  color: var(--text-sub);
}

.my-house__actions {
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 8px;
  flex-shrink: 0;
}

@media (max-width: 600px) {
  .my-house {
    flex-direction: column;
  }

  .my-house__main img {
    width: 100px;
    height: 76px;
  }

  .my-house__actions {
    flex-direction: row;
    justify-content: flex-end;
  }
}
</style>
