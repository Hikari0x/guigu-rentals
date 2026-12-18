<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { RouterLink, useRouter } from 'vue-router'
import { assetUrl } from '@/api/http'
import { fetchHomeInfo } from '@/api/pages'
import type { HomeData } from '@/api/types'
import ErrorState from '@/components/ErrorState.vue'

const router = useRouter()
const data = ref<HomeData | null>(null)
const loading = ref(true)
const error = ref('')
const keyword = ref('')

const heroImage = computed(() => {
  const first = data.value?.bannerList[0]
  return first ? assetUrl(first.imageURL) : ''
})

function load(): void {
  loading.value = true
  error.value = ''
  fetchHomeInfo()
    .then((result) => {
      data.value = result
    })
    .catch((e: unknown) => {
      error.value = e instanceof Error ? e.message : '首页加载失败'
    })
    .finally(() => {
      loading.value = false
    })
}

function search(): void {
  void router.push({ name: 'find', query: keyword.value ? { keyword: keyword.value } : undefined })
}

onMounted(load)
</script>

<template>
  <div class="home">
    <section class="hero" :style="heroImage ? { backgroundImage: `url(${heroImage})` } : undefined">
      <div class="hero__overlay"></div>
      <div class="hero__content">
        <p class="hero__eyebrow">SILICON VALLEY RENTALS</p>
        <h1 class="hero__title">找到离你最近的理想合租房</h1>
        <p class="hero__desc">真实房源 · 在线预约 · 拎包入住</p>

        <form class="hero__search" @submit.prevent="search">
          <input
            v-model="keyword"
            class="hero__input"
            type="search"
            placeholder="输入小区、地址或关键词，如：望京"
            aria-label="搜索房源"
          />
          <button type="submit" class="btn btn--primary">搜索房源</button>
        </form>
      </div>
    </section>

    <div v-if="loading" class="home__skeleton">
      <div class="skeleton home__skeleton-block"></div>
      <div class="skeleton home__skeleton-block"></div>
    </div>

    <ErrorState v-else-if="error" :message="error" @retry="load" />

    <template v-else-if="data">
      <section v-if="data.navList.length" class="quick-nav card">
        <RouterLink
          v-for="nav in data.navList"
          :key="nav.id"
          :to="{ name: 'find' }"
          class="quick-nav__item"
        >
          <img :src="assetUrl(nav.imageURL)" :alt="nav.title" loading="lazy" />
          <span>{{ nav.title }}</span>
        </RouterLink>
      </section>

      <section v-if="data.tileList.length" class="section">
        <div class="section__head">
          <h2 class="section__title">热门好房</h2>
          <RouterLink :to="{ name: 'find' }" class="section__sub">查看更多 →</RouterLink>
        </div>
        <div class="tiles">
          <RouterLink
            v-for="tile in data.tileList"
            :key="tile.id"
            :to="{ name: 'find' }"
            class="tile"
          >
            <img :src="assetUrl(tile.imageURL)" :alt="tile.title" loading="lazy" />
            <div class="tile__text">
              <span class="tile__title">{{ tile.title }}</span>
              <span v-if="tile.sub_title" class="tile__sub">{{ tile.sub_title }}</span>
            </div>
          </RouterLink>
        </div>
      </section>

      <section v-if="data.planList.length" class="section">
        <div class="section__head">
          <h2 class="section__title">租房方案</h2>
          <span class="section__sub">总有一款适合你</span>
        </div>
        <div class="plans">
          <RouterLink
            v-for="plan in data.planList"
            :key="plan.id"
            :to="{ name: 'find' }"
            class="plan"
          >
            <img :src="assetUrl(plan.imageURL)" alt="租房方案" loading="lazy" />
          </RouterLink>
        </div>
      </section>

      <RouterLink v-if="data.adPicture" :to="{ name: 'find' }" class="section ad-banner">
        <img :src="assetUrl(data.adPicture)" alt="活动" loading="lazy" />
      </RouterLink>
    </template>
  </div>
</template>

<style scoped>
.hero {
  position: relative;
  border-radius: var(--radius-lg);
  overflow: hidden;
  min-height: 340px;
  background: linear-gradient(135deg, #25b79a, #108c78);
  background-size: cover;
  background-position: center;
  display: flex;
  align-items: center;
}

.hero__overlay {
  position: absolute;
  inset: 0;
  background: linear-gradient(100deg, rgba(8, 46, 40, 0.82) 0%, rgba(8, 46, 40, 0.42) 55%, rgba(8, 46, 40, 0.1) 100%);
}

.hero__content {
  position: relative;
  padding: 48px 44px;
  color: #fff;
  max-width: 640px;
}

.hero__eyebrow {
  font-size: 12px;
  letter-spacing: 3px;
  opacity: 0.72;
  margin-bottom: 12px;
}

.hero__title {
  font-size: 38px;
  line-height: 1.25;
  font-weight: 700;
}

.hero__desc {
  margin-top: 10px;
  font-size: 14px;
  opacity: 0.85;
}

.hero__search {
  display: flex;
  gap: 8px;
  margin-top: 26px;
  background: rgba(255, 255, 255, 0.96);
  padding: 6px;
  border-radius: 999px;
  max-width: 520px;
}

.hero__input {
  flex: 1;
  border: none;
  outline: none;
  background: transparent;
  padding: 0 16px;
  font-size: 14px;
  min-width: 0;
}

.home__skeleton {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 16px;
  margin-top: 24px;
}

.home__skeleton-block {
  height: 180px;
}

.quick-nav {
  margin-top: 18px;
  padding: 18px 14px;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(96px, 1fr));
  gap: 14px;
}

.quick-nav__item {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  color: var(--text);
  padding: 6px;
  border-radius: var(--radius-sm);
  transition: background 0.2s;
}

.quick-nav__item:hover {
  background: var(--primary-light);
}

.quick-nav__item img {
  width: 44px;
  height: 44px;
  border-radius: 12px;
  object-fit: cover;
}

.tiles {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 16px;
}

.tile {
  position: relative;
  border-radius: var(--radius);
  overflow: hidden;
  aspect-ratio: 16 / 9;
  background: #eef0f2;
}

.tile img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  transition: transform 0.35s;
}

.tile:hover img {
  transform: scale(1.05);
}

.tile__text {
  position: absolute;
  inset: auto 0 0 0;
  padding: 28px 14px 12px;
  background: linear-gradient(transparent, rgba(0, 0, 0, 0.62));
  color: #fff;
  display: flex;
  flex-direction: column;
}

.tile__title {
  font-size: 15px;
  font-weight: 600;
}

.tile__sub {
  font-size: 12px;
  opacity: 0.85;
}

.plans {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 14px;
}

.plan {
  border-radius: var(--radius);
  overflow: hidden;
  background: #fff;
  border: 1px solid var(--border);
}

.plan img {
  width: 100%;
  aspect-ratio: 4 / 3;
  object-fit: cover;
}

.ad-banner img {
  width: 100%;
  border-radius: var(--radius);
}

@media (max-width: 600px) {
  .hero {
    min-height: 300px;
  }

  .hero__content {
    padding: 32px 22px;
  }

  .hero__title {
    font-size: 26px;
  }

  .hero__search {
    flex-direction: column;
    border-radius: var(--radius);
    padding: 10px;
  }

  .hero__input {
    height: 40px;
  }

  .home__skeleton {
    grid-template-columns: 1fr;
  }
}
</style>
