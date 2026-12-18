<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { fetchCities, fetchDistricts, fetchProvinces } from '@/api/region'
import { searchHouses } from '@/api/house'
import type { City, District, Province, RoomCard } from '@/api/types'
import { usePagedList } from '@/composables/usePagedList'
import EmptyState from '@/components/EmptyState.vue'
import ErrorState from '@/components/ErrorState.vue'
import LoadMore from '@/components/LoadMore.vue'
import RoomCardView from '@/components/RoomCard.vue'

const route = useRoute()

const priceOptions = [
  { label: '价格不限' },
  { label: '1000元以下', min: undefined, max: 1000 },
  { label: '1000-2000元', min: 1000, max: 2000 },
  { label: '2000-3000元', min: 2000, max: 3000 },
  { label: '3000-5000元', min: 3000, max: 5000 },
  { label: '5000元以上', min: 5000, max: undefined }
]

const payOptions = ['付款不限', '月付', '季付', '半年付', '年付']

const sortOptions = [
  { label: '综合排序', by: undefined, type: undefined },
  { label: '租金最低', by: 'price', type: 'asc' },
  { label: '租金最高', by: 'price', type: 'desc' },
  { label: '面积最大', by: 'area', type: 'desc' }
]

const keyword = ref(typeof route.query.keyword === 'string' ? route.query.keyword : '')
const priceIdx = ref(0)
const payIdx = ref(0)
const sortIdx = ref(0)

const provinces = ref<Province[]>([])
const cities = ref<City[]>([])
const districts = ref<District[]>([])
const provinceCode = ref('')
const cityCode = ref('')
const districtCode = ref('')

const list = usePagedList<RoomCard>((page, limit) => {
  const price = priceOptions[priceIdx.value]
  const sort = sortOptions[sortIdx.value]
  return searchHouses({
    page,
    limit,
    keyword: keyword.value,
    provinceCode: provinceCode.value,
    cityCode: cityCode.value,
    districtCode: districtCode.value,
    minRent: price?.min,
    maxRent: price?.max,
    paymentType: payIdx.value > 0 ? payOptions[payIdx.value] : undefined,
    orderBy: sort?.by,
    orderType: sort?.type
  })
}, 12)

const hasFilter = computed(
  () =>
    provinceCode.value !== '' ||
    priceIdx.value > 0 ||
    payIdx.value > 0 ||
    sortIdx.value > 0 ||
    keyword.value !== ''
)

const filterSummary = computed(() => {
  const parts: string[] = []
  const province = provinces.value.find((item) => item.code === provinceCode.value)
  const city = cities.value.find((item) => item.code === cityCode.value)
  const district = districts.value.find((item) => item.code === districtCode.value)
  if (district) {
    parts.push(district.name)
  } else if (city) {
    parts.push(city.name)
  } else if (province) {
    parts.push(province.name)
  }
  if (priceIdx.value > 0) {
    parts.push(priceOptions[priceIdx.value].label)
  }
  if (payIdx.value > 0) {
    parts.push(payOptions[payIdx.value])
  }
  if (sortIdx.value > 0) {
    parts.push(sortOptions[sortIdx.value].label)
  }
  return parts.length ? parts.join(' · ') : '全部房源'
})

let keywordTimer = 0

watch(keyword, () => {
  window.clearTimeout(keywordTimer)
  keywordTimer = window.setTimeout(() => {
    void list.reload()
  }, 350)
})

function reload(): void {
  void list.reload()
}

async function onProvinceChange(): Promise<void> {
  cityCode.value = ''
  districtCode.value = ''
  cities.value = []
  districts.value = []
  if (provinceCode.value) {
    try {
      cities.value = await fetchCities(provinceCode.value)
    } catch {
      cities.value = []
    }
  }
  reload()
}

async function onCityChange(): Promise<void> {
  districtCode.value = ''
  districts.value = []
  if (cityCode.value) {
    try {
      districts.value = await fetchDistricts(cityCode.value)
    } catch {
      districts.value = []
    }
  }
  reload()
}

function onDistrictChange(): void {
  reload()
}

function onPrice(index: number): void {
  priceIdx.value = index
  reload()
}

function onPay(index: number): void {
  payIdx.value = index
  reload()
}

function onSort(index: number): void {
  sortIdx.value = index
  reload()
}

function clearFilters(): void {
  keyword.value = ''
  provinceCode.value = ''
  cityCode.value = ''
  districtCode.value = ''
  cities.value = []
  districts.value = []
  priceIdx.value = 0
  payIdx.value = 0
  sortIdx.value = 0
  reload()
}

const sentinel = ref<HTMLElement | null>(null)
let observer: IntersectionObserver | null = null

onMounted(async () => {
  void list.reload()
  try {
    provinces.value = await fetchProvinces()
  } catch {
    provinces.value = []
  }
  if (typeof IntersectionObserver !== 'undefined') {
    observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) {
        void list.loadMore()
      }
    })
    if (sentinel.value) {
      observer.observe(sentinel.value)
    }
  }
})

watch(sentinel, (element) => {
  if (observer && element) {
    observer.observe(element)
  }
})

onBeforeUnmount(() => {
  window.clearTimeout(keywordTimer)
  observer?.disconnect()
  observer = null
})
</script>

<template>
  <div class="find">
    <div class="find__head">
      <div>
        <h1 class="page-title">找房</h1>
        <p class="page-subtitle">{{ filterSummary }} · 共 {{ list.total.value }} 套</p>
      </div>
      <div class="find__search">
        <input
          v-model="keyword"
          class="input"
          type="search"
          placeholder="搜索小区 / 地址 / 关键词"
          aria-label="搜索房源"
        />
      </div>
    </div>

    <section class="filters card">
      <div class="filters__row">
        <span class="filters__label">区域</span>
        <select v-model="provinceCode" class="select" aria-label="省份" @change="onProvinceChange">
          <option value="">省份</option>
          <option v-for="item in provinces" :key="item.code" :value="item.code">{{ item.name }}</option>
        </select>
        <select
          v-model="cityCode"
          class="select"
          aria-label="城市"
          :disabled="!provinceCode"
          @change="onCityChange"
        >
          <option value="">城市</option>
          <option v-for="item in cities" :key="item.code" :value="item.code">{{ item.name }}</option>
        </select>
        <select
          v-model="districtCode"
          class="select"
          aria-label="区县"
          :disabled="!cityCode"
          @change="onDistrictChange"
        >
          <option value="">区县</option>
          <option v-for="item in districts" :key="item.code" :value="item.code">{{ item.name }}</option>
        </select>
        <button v-if="hasFilter" type="button" class="btn btn--ghost btn--sm" @click="clearFilters">
          清空筛选
        </button>
      </div>

      <div class="filters__row">
        <span class="filters__label">价格</span>
        <button
          v-for="(item, index) in priceOptions"
          :key="item.label"
          type="button"
          class="chip"
          :class="{ 'is-active': priceIdx === index }"
          @click="onPrice(index)"
        >
          {{ item.label }}
        </button>
      </div>

      <div class="filters__row">
        <span class="filters__label">付款</span>
        <button
          v-for="(item, index) in payOptions"
          :key="item"
          type="button"
          class="chip"
          :class="{ 'is-active': payIdx === index }"
          @click="onPay(index)"
        >
          {{ item }}
        </button>
      </div>

      <div class="filters__row">
        <span class="filters__label">排序</span>
        <button
          v-for="(item, index) in sortOptions"
          :key="item.label"
          type="button"
          class="chip"
          :class="{ 'is-active': sortIdx === index }"
          @click="onSort(index)"
        >
          {{ item.label }}
        </button>
      </div>
    </section>

    <div v-if="list.loading.value" class="page-loading">
      <span class="spinner"></span>
      正在为你找房...
    </div>

    <ErrorState v-else-if="list.error.value" :message="list.error.value" @retry="reload" />

    <EmptyState
      v-else-if="list.items.value.length === 0"
      title="没有找到符合条件的房源"
      description="试试调整筛选条件或关键词"
    >
      <button type="button" class="btn btn--primary btn--sm" @click="clearFilters">重置筛选</button>
    </EmptyState>

    <template v-else>
      <div class="grid find__grid">
        <RoomCardView v-for="card in list.items.value" :key="card.id" :card="card" />
      </div>
      <div ref="sentinel"></div>
      <LoadMore :loading="list.loadingMore.value" :has-more="list.hasMore.value" />
    </template>
  </div>
</template>

<style scoped>
.find__head {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 16px;
}

.find__search {
  width: min(380px, 100%);
}

.filters {
  margin-top: 18px;
  padding: 16px 18px;
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.filters__row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
}

.filters__label {
  width: 40px;
  flex-shrink: 0;
  font-size: 13px;
  color: var(--text-sub);
}

.filters .select {
  width: 130px;
  padding: 7px 10px;
  font-size: 13px;
}

.filters .btn {
  margin-left: auto;
}

.find__grid {
  margin-top: 18px;
}

@media (max-width: 600px) {
  .filters__label {
    width: 100%;
  }

  .filters .select {
    flex: 1;
    min-width: 0;
  }

  .filters .btn {
    margin-left: 0;
  }
}
</style>
