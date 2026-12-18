<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { assetUrl } from '@/api/http'
import { fetchHouseDetail } from '@/api/house'
import { recordBrowse, toggleFavorite } from '@/api/favorite'
import { bookHouse } from '@/api/reservation'
import type { RoomDetail } from '@/api/types'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import { toast } from '@/lib/toast'
import { useAuthStore } from '@/stores/auth'
import { useFavoritesStore } from '@/stores/favorites'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const favorites = useFavoritesStore()

const houseId = computed(() => String(route.params.id ?? ''))
const detail = ref<RoomDetail | null>(null)
const loading = ref(true)
const error = ref('')
const favorited = ref(false)
const favoriting = ref(false)
const activeImage = ref(0)

const bookingVisible = ref(false)
const bookingDate = ref('')
const bookingComment = ref('')
const booking = ref(false)

const termLabels = [
  'checkInTime',
  'term',
  'seeTime',
  'year',
  'renovation',
  'grounding',
  'heating',
  'green',
  'protection',
  'house'
]

const today = new Date().toISOString().slice(0, 10)

const images = computed<string[]>(() => {
  if (!detail.value) {
    return []
  }
  return detail.value.housePicture.flatMap((group) => group.picList.map((pic) => assetUrl(pic)))
})

const cover = computed(() => images.value[activeImage.value] ?? '')

const termItems = computed(() => {
  const term = detail.value?.rentTerm
  if (!term) {
    return []
  }
  return termLabels
    .map((key) => term[key])
    .filter((value): value is string => Boolean(value))
})

function load(): void {
  if (!houseId.value) {
    loading.value = false
    error.value = '缺少房源参数'
    return
  }
  loading.value = true
  error.value = ''
  fetchHouseDetail(houseId.value)
    .then((result) => {
      detail.value = result
      if (auth.isLoggedIn) {
        recordBrowse(houseId.value).catch(() => undefined)
        favorites
          .ensureLoaded()
          .then(() => {
            favorited.value = favorites.has(houseId.value)
          })
          .catch(() => undefined)
      }
    })
    .catch((e: unknown) => {
      error.value = e instanceof Error ? e.message : '房源加载失败'
    })
    .finally(() => {
      loading.value = false
    })
}

async function onFavorite(): Promise<void> {
  if (!auth.isLoggedIn) {
    toast('请先登录', 'info')
    await router.push({ name: 'login', query: { redirect: route.fullPath } })
    return
  }
  if (favoriting.value) {
    return
  }
  favoriting.value = true
  try {
    const result = await toggleFavorite(houseId.value)
    favorited.value = result.favorited
    favorites.mark(result.houseId, result.favorited)
    toast(result.favorited ? '已加入收藏' : '已取消收藏', 'success')
  } catch (e) {
    toast(e instanceof Error ? e.message : '操作失败', 'error')
  } finally {
    favoriting.value = false
  }
}

function openBooking(): void {
  if (!auth.isLoggedIn) {
    toast('请先登录', 'info')
    void router.push({ name: 'login', query: { redirect: route.fullPath } })
    return
  }
  if (!bookingDate.value) {
    bookingDate.value = today
  }
  bookingVisible.value = true
}

async function submitBooking(): Promise<void> {
  if (!bookingDate.value) {
    toast('请选择看房日期', 'error')
    return
  }
  booking.value = true
  try {
    await bookHouse(houseId.value, bookingDate.value, bookingComment.value)
    bookingVisible.value = false
    bookingComment.value = ''
    toast('预约成功，房东会尽快联系你', 'success')
  } catch (e) {
    toast(e instanceof Error ? e.message : '预约失败', 'error')
  } finally {
    booking.value = false
  }
}

onMounted(load)
</script>

<template>
  <div class="detail">
    <button type="button" class="detail__back" @click="router.back()">← 返回</button>

    <div v-if="loading" class="page-loading">
      <span class="spinner"></span>
      房源加载中...
    </div>

    <ErrorState v-else-if="error" :message="error" @retry="load" />

    <EmptyState v-else-if="!detail" title="房源不存在" description="该房源可能已下架" />

    <template v-else>
      <div class="detail__gallery card">
        <div class="detail__main-image">
          <img v-if="cover" :src="cover" :alt="detail.houseTitle" />
          <div v-else class="detail__image-fallback">暂无图片</div>
        </div>
        <div v-if="images.length > 1" class="detail__thumbs">
          <button
            v-for="(pic, index) in images"
            :key="pic + index"
            type="button"
            class="detail__thumb"
            :class="{ 'is-active': activeImage === index }"
            @click="activeImage = index"
          >
            <img :src="pic" alt="" loading="lazy" />
          </button>
        </div>
      </div>

      <section class="detail__summary card">
        <div class="detail__price-row">
          <span class="price detail__price">{{ detail.rentPrice || detail.rentPriceListing }}</span>
          <span class="muted">{{ detail.rentTerm?.term || detail.rentPriceUnit }}</span>
          <span v-if="detail.rentArea" class="badge detail__area">{{ detail.rentArea }}</span>
        </div>
        <h1 class="detail__title">{{ detail.houseTitle }}</h1>
        <p class="detail__address">{{ detail.address }}</p>
        <p v-if="detail.distance_info" class="detail__distance">
          {{ detail.distance_info.name }} · {{ detail.distance_info.line }} · {{ detail.distance_info.distance }}
        </p>
        <div v-if="detail.tags.length" class="detail__tags">
          <span v-for="tag in detail.tags" :key="tag.name" class="room-tag">{{ tag.name }}</span>
        </div>
      </section>

      <section v-if="detail.metaInfo?.length" class="detail__section card">
        <h2 class="detail__section-title">房源信息</h2>
        <dl class="meta-list">
          <div v-for="item in detail.metaInfo" :key="item.name" class="meta-list__row">
            <dt>{{ item.name }}</dt>
            <dd>{{ item.desc }}</dd>
          </div>
        </dl>
      </section>

      <section v-if="termItems.length" class="detail__section card">
        <h2 class="detail__section-title">租约说明</h2>
        <div class="detail__chips">
          <span v-for="item in termItems" :key="item" class="detail__chip">{{ item }}</span>
        </div>
      </section>

      <section v-if="detail.discounts?.length" class="detail__section card">
        <h2 class="detail__section-title">费用优惠</h2>
        <div class="discount-list">
          <div v-for="item in detail.discounts" :key="item.txt" class="discount">
            <img :src="assetUrl(item.image)" alt="" loading="lazy" />
            <div>
              <p>{{ item.txt }}</p>
              <span v-if="item.tagTxt" class="badge badge--warn">{{ item.tagTxt }}</span>
            </div>
          </div>
        </div>
      </section>

      <section v-if="detail.householdItem?.length" class="detail__section card">
        <h2 class="detail__section-title">房屋配套</h2>
        <div v-for="group in detail.householdItem" :key="group.name" class="household">
          <p class="household__name">{{ group.name }}</p>
          <div class="household__grid">
            <div v-for="item in group.itemList" :key="group.name + item.value" class="household__item">
              <img :src="assetUrl(item.icon)" alt="" loading="lazy" />
              <span>{{ item.value }}</span>
            </div>
          </div>
        </div>
      </section>

      <section v-if="detail.support?.length" class="detail__section card">
        <h2 class="detail__section-title">服务支持</h2>
        <div class="support-grid">
          <div v-for="item in detail.support" :key="item.title" class="support">
            <img :src="assetUrl(item.image)" alt="" loading="lazy" />
            <p>{{ item.title }}</p>
            <span>{{ item.subTitle }}</span>
          </div>
        </div>
      </section>

      <section v-if="detail.rentInfo?.length" class="detail__section card">
        <h2 class="detail__section-title">室友信息</h2>
        <div class="roommate-list">
          <div v-for="item in detail.rentInfo" :key="item.title" class="roommate">
            <img :src="assetUrl(item.image)" alt="" loading="lazy" />
            <div>
              <p>{{ item.title }}</p>
              <span>{{ item.userTag }}</span>
            </div>
          </div>
        </div>
      </section>

      <div class="detail__bar">
        <button type="button" class="detail__fav" :class="{ 'is-active': favorited }" @click="onFavorite">
          <span class="detail__fav-icon">{{ favorited ? '♥' : '♡' }}</span>
          <span>{{ favorited ? '已收藏' : '收藏' }}</span>
        </button>
        <button type="button" class="btn btn--primary detail__book" @click="openBooking">立即预约看房</button>
      </div>

      <div v-if="bookingVisible" class="modal" role="dialog" aria-modal="true" @click.self="bookingVisible = false">
        <div class="modal__panel">
          <h3 class="modal__title">预约看房</h3>
          <p class="modal__sub">{{ detail.houseTitle }}</p>
          <label class="field modal__field">
            <span class="field__label">看房日期</span>
            <input v-model="bookingDate" class="input" type="date" :min="today" />
          </label>
          <label class="field modal__field">
            <span class="field__label">备注（选填）</span>
            <textarea
              v-model="bookingComment"
              class="textarea"
              placeholder="方便联系的时间、人数等"
            ></textarea>
          </label>
          <div class="modal__actions">
            <button type="button" class="btn btn--ghost" @click="bookingVisible = false">取消</button>
            <button type="button" class="btn btn--primary" :disabled="booking" @click="submitBooking">
              {{ booking ? '提交中...' : '确认预约' }}
            </button>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<style scoped>
.detail {
  padding-bottom: 72px;
}

.detail__back {
  border: none;
  background: transparent;
  color: var(--text-sub);
  font-size: 13px;
  cursor: pointer;
  padding: 0 0 12px;
}

.detail__back:hover {
  color: var(--primary);
}

.detail__gallery {
  overflow: hidden;
}

.detail__main-image {
  aspect-ratio: 16 / 9;
  background: #eef0f2;
}

.detail__main-image img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.detail__image-fallback {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  color: var(--text-light);
}

.detail__thumbs {
  display: flex;
  gap: 8px;
  padding: 10px;
  overflow-x: auto;
}

.detail__thumb {
  width: 84px;
  height: 60px;
  border-radius: 8px;
  overflow: hidden;
  border: 2px solid transparent;
  padding: 0;
  cursor: pointer;
  flex-shrink: 0;
  background: none;
}

.detail__thumb.is-active {
  border-color: var(--primary);
}

.detail__thumb img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.detail__summary {
  margin-top: 16px;
  padding: 22px 24px;
}

.detail__price-row {
  display: flex;
  align-items: baseline;
  gap: 8px;
}

.detail__price {
  font-size: 30px;
}

.detail__area {
  margin-left: auto;
}

.detail__title {
  margin-top: 10px;
  font-size: 22px;
  font-weight: 700;
}

.detail__address {
  margin-top: 6px;
  color: var(--text-sub);
  font-size: 13px;
}

.detail__distance {
  margin-top: 4px;
  color: var(--text-sub);
  font-size: 12px;
}

.detail__tags {
  margin-top: 12px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.room-tag {
  padding: 3px 10px;
  border-radius: 6px;
  background: var(--primary-light);
  color: var(--primary);
  font-size: 12px;
}

.detail__section {
  margin-top: 16px;
  padding: 20px 24px 24px;
}

.detail__section-title {
  font-size: 17px;
  font-weight: 700;
  margin-bottom: 14px;
}

.meta-list {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 10px 24px;
}

.meta-list__row {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  padding: 6px 0;
  border-bottom: 1px dashed var(--border);
}

.meta-list dt {
  color: var(--text-sub);
  font-size: 13px;
}

.meta-list dd {
  margin: 0;
  font-size: 13px;
}

.detail__chips {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.detail__chip {
  padding: 5px 12px;
  border-radius: 8px;
  background: var(--bg);
  font-size: 12px;
}

.discount-list {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.discount {
  display: flex;
  gap: 12px;
  align-items: center;
}

.discount img {
  width: 52px;
  height: 52px;
  border-radius: 10px;
  object-fit: cover;
}

.discount p {
  font-size: 13px;
}

.household + .household {
  margin-top: 14px;
}

.household__name {
  font-size: 13px;
  color: var(--text-sub);
  margin-bottom: 8px;
}

.household__grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(88px, 1fr));
  gap: 10px;
}

.household__item {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 4px;
  padding: 8px 4px;
  border-radius: 10px;
  background: var(--bg);
  font-size: 12px;
}

.household__item img {
  width: 30px;
  height: 30px;
  object-fit: contain;
}

.support-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
  gap: 12px;
}

.support {
  padding: 14px;
  border-radius: var(--radius-sm);
  background: var(--bg);
  display: flex;
  flex-direction: column;
  gap: 4px;
}

.support img {
  width: 34px;
  height: 34px;
  object-fit: contain;
}

.support p {
  font-size: 13px;
  font-weight: 600;
}

.support span {
  font-size: 12px;
  color: var(--text-sub);
}

.roommate-list {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 12px;
}

.roommate {
  display: flex;
  gap: 10px;
  align-items: center;
  padding: 10px;
  border-radius: var(--radius-sm);
  background: var(--bg);
}

.roommate img {
  width: 38px;
  height: 38px;
  border-radius: 50%;
  object-fit: cover;
}

.roommate p {
  font-size: 13px;
}

.roommate span {
  font-size: 12px;
  color: var(--text-sub);
}

.detail__bar {
  position: fixed;
  left: 0;
  right: 0;
  bottom: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  gap: 16px;
  max-width: var(--page-width);
  margin: 0 auto;
  padding: 10px 20px calc(10px + env(safe-area-inset-bottom));
  background: rgba(255, 255, 255, 0.96);
  backdrop-filter: blur(10px);
  border-top: 1px solid var(--border);
}

.detail__fav {
  display: inline-flex;
  flex-direction: column;
  align-items: center;
  gap: 2px;
  border: none;
  background: none;
  color: var(--text-sub);
  font-size: 11px;
  cursor: pointer;
  padding: 0 6px;
}

.detail__fav.is-active {
  color: var(--warn);
}

.detail__fav-icon {
  font-size: 20px;
  line-height: 1.1;
}

.detail__book {
  flex: 1;
  height: 46px;
  font-size: 15px;
}

.modal {
  position: fixed;
  inset: 0;
  z-index: 50;
  background: rgba(0, 0, 0, 0.45);
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 20px;
}

.modal__panel {
  width: min(420px, 100%);
  background: #fff;
  border-radius: var(--radius-lg);
  padding: 24px;
}

.modal__title {
  font-size: 19px;
  font-weight: 700;
}

.modal__sub {
  margin-top: 4px;
  font-size: 13px;
  color: var(--text-sub);
}

.modal__field {
  margin-top: 16px;
}

.modal__actions {
  margin-top: 22px;
  display: flex;
  justify-content: flex-end;
  gap: 10px;
}

@media (max-width: 600px) {
  .detail__summary,
  .detail__section {
    padding: 16px;
  }

  .detail__title {
    font-size: 19px;
  }

  .detail__price {
    font-size: 24px;
  }

  .detail__bar {
    padding: 8px 14px calc(8px + env(safe-area-inset-bottom));
  }
}
</style>
