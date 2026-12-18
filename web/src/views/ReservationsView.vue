<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { fetchReservations, updateReservationStatus } from '@/api/reservation'
import { assetUrl } from '@/api/http'
import type { ReservationItem } from '@/api/types'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import { toast } from '@/lib/toast'

const items = ref<ReservationItem[]>([])
const loading = ref(true)
const error = ref('')
const acting = ref<number | null>(null)

const statusMap: Record<string, { label: string; className: string }> = {
  pending: { label: '待确认', className: 'badge badge--warn' },
  confirmed: { label: '已确认', className: 'badge' },
  completed: { label: '已完成', className: 'badge badge--muted' },
  cancelled: { label: '已取消', className: 'badge badge--muted' }
}

function statusOf(status: string): { label: string; className: string } {
  return statusMap[status] ?? { label: status, className: 'badge badge--muted' }
}

function canCancel(status: string): boolean {
  return status === 'pending' || status === 'confirmed'
}

function load(): void {
  loading.value = true
  error.value = ''
  fetchReservations()
    .then((result) => {
      items.value = result
    })
    .catch((e: unknown) => {
      error.value = e instanceof Error ? e.message : '预约加载失败'
    })
    .finally(() => {
      loading.value = false
    })
}

async function cancel(item: ReservationItem): Promise<void> {
  const id = Number(item.id)
  if (Number.isNaN(id)) {
    return
  }
  acting.value = id
  try {
    const result = await updateReservationStatus(id, 'cancelled')
    items.value = items.value.map((record) =>
      record.id === item.id ? { ...record, status: result.status } : record
    )
    toast('预约已取消', 'success')
  } catch (e) {
    toast(e instanceof Error ? e.message : '操作失败', 'error')
  } finally {
    acting.value = null
  }
}

onMounted(load)
</script>

<template>
  <div>
    <h1 class="page-title">我的预约</h1>
    <p class="page-subtitle">共 {{ items.length }} 条预约记录</p>

    <div v-if="loading" class="page-loading">
      <span class="spinner"></span>
      加载中...
    </div>

    <ErrorState v-else-if="error" :message="error" @retry="load" />

    <EmptyState
      v-else-if="items.length === 0"
      title="暂无预约记录"
      description="在房源详情页可以预约看房"
    >
      <RouterLink to="/find" class="btn btn--primary btn--sm">去找房</RouterLink>
    </EmptyState>

    <div v-else class="reservation-list">
      <article v-for="item in items" :key="item.id" class="reservation card">
        <RouterLink :to="`/house/${item.houseId}`" class="reservation__main">
          <img :src="assetUrl(item.img)" :alt="item.title" loading="lazy" />
          <div class="reservation__info">
            <div class="reservation__top">
              <h2 class="reservation__title">{{ item.title }}</h2>
              <span :class="statusOf(item.status).className">{{ statusOf(item.status).label }}</span>
            </div>
            <p class="reservation__sub">{{ item.subTitle }}</p>
            <p v-if="item.distanceInfo" class="reservation__meta">{{ item.distanceInfo }}</p>
            <p class="reservation__date">看房日期：{{ item.date || '待协商' }}</p>
            <p v-if="item.comment" class="reservation__comment">备注：{{ item.comment }}</p>
          </div>
        </RouterLink>
        <div class="reservation__footer">
          <span class="price">{{ item.rentPrice }}</span>
          <button
            v-if="canCancel(item.status)"
            type="button"
            class="btn btn--danger btn--sm"
            :disabled="acting === Number(item.id)"
            @click="cancel(item)"
          >
            {{ acting === Number(item.id) ? '取消中...' : '取消预约' }}
          </button>
        </div>
      </article>
    </div>
  </div>
</template>

<style scoped>
.reservation-list {
  display: flex;
  flex-direction: column;
  gap: 14px;
}

.reservation {
  padding: 14px 16px;
  transition: box-shadow 0.2s;
}

.reservation:hover {
  box-shadow: var(--shadow);
}

.reservation__main {
  display: flex;
  gap: 14px;
}

.reservation__main img {
  width: 132px;
  height: 96px;
  border-radius: var(--radius-sm);
  object-fit: cover;
  flex-shrink: 0;
  background: #eef0f2;
}

.reservation__info {
  flex: 1;
  min-width: 0;
}

.reservation__top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
}

.reservation__title {
  font-size: 15px;
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.reservation__sub {
  margin-top: 2px;
  font-size: 12px;
  color: var(--text-sub);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.reservation__meta {
  font-size: 12px;
  color: var(--text-light);
}

.reservation__date {
  margin-top: 6px;
  font-size: 12px;
  color: var(--text-sub);
}

.reservation__comment {
  margin-top: 2px;
  font-size: 12px;
  color: var(--text-sub);
}

.reservation__footer {
  margin-top: 12px;
  padding-top: 12px;
  border-top: 1px dashed var(--border);
  display: flex;
  align-items: center;
  justify-content: space-between;
}

@media (max-width: 600px) {
  .reservation__main {
    flex-direction: column;
  }

  .reservation__main img {
    width: 100%;
    height: 160px;
  }
}
</style>
