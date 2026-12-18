<script setup lang="ts">
import { computed } from 'vue'
import { RouterLink, RouterView, useRoute, useRouter } from 'vue-router'
import ToastHost from '@/components/ToastHost.vue'
import { useAuthStore } from '@/stores/auth'
import { useFavoritesStore } from '@/stores/favorites'

const auth = useAuthStore()
const favorites = useFavoritesStore()
const router = useRouter()
const route = useRoute()

const navs = [
  { name: 'home', label: '首页', to: '/' },
  { name: 'find', label: '找房', to: '/find' },
  { name: 'favorites', label: '我的收藏', to: '/favorites' },
  { name: 'history', label: '浏览历史', to: '/history' },
  { name: 'reservations', label: '我的预约', to: '/reservations' },
  { name: 'my-houses', label: '我的发布', to: '/my-houses' }
]

const activeName = computed(() => route.name)

function onLogout(): void {
  auth.logout()
  favorites.clear()
  void router.push('/')
}
</script>

<template>
  <div class="app-shell">
    <header class="app-header">
      <div class="app-header__inner">
        <RouterLink to="/" class="brand">
          <span class="brand__mark">硅</span>
          <span class="brand__name">硅谷租房</span>
        </RouterLink>

        <nav class="main-nav" aria-label="主导航">
          <RouterLink
            v-for="item in navs"
            :key="item.name"
            :to="item.to"
            class="main-nav__link"
            :class="{ 'is-active': activeName === item.name }"
          >
            {{ item.label }}
          </RouterLink>
        </nav>

        <div class="user-area">
          <template v-if="auth.isLoggedIn">
            <RouterLink to="/mine" class="user-chip">
              <img v-if="auth.user?.avatar" :src="auth.user.avatar" alt="" class="user-chip__avatar" />
              <span v-else class="user-chip__avatar user-chip__avatar--fallback">{{ auth.nickname.slice(0, 1) }}</span>
              <span class="user-chip__name">{{ auth.nickname }}</span>
            </RouterLink>
            <button type="button" class="btn btn--ghost btn--sm" @click="onLogout">退出</button>
          </template>
          <RouterLink v-else to="/login" class="btn btn--primary btn--sm">登录 / 注册</RouterLink>
        </div>
      </div>
    </header>

    <main class="app-main">
      <RouterView />
    </main>

    <footer class="app-footer">
      <div class="app-footer__inner">
        <span>硅谷租房 · 让租房更简单</span>
        <span class="app-footer__meta">演示环境 · 数据来自本地 FastAPI 服务</span>
      </div>
    </footer>

    <ToastHost />
  </div>
</template>

<style scoped>
.app-shell {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
}

.app-header {
  position: sticky;
  top: 0;
  z-index: 20;
  background: rgba(255, 255, 255, 0.94);
  backdrop-filter: blur(10px);
  border-bottom: 1px solid var(--border);
}

.app-header__inner {
  max-width: var(--page-width);
  margin: 0 auto;
  height: 64px;
  display: flex;
  align-items: center;
  gap: 24px;
  padding: 0 20px;
}

.brand {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
}

.brand__mark {
  width: 34px;
  height: 34px;
  border-radius: 10px;
  background: var(--primary);
  color: #fff;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  font-weight: 700;
  font-size: 18px;
}

.brand__name {
  font-size: 18px;
  font-weight: 700;
  color: var(--text);
}

.main-nav {
  display: flex;
  gap: 4px;
  overflow-x: auto;
  scrollbar-width: none;
  flex: 1;
}

.main-nav::-webkit-scrollbar {
  display: none;
}

.main-nav__link {
  padding: 8px 12px;
  border-radius: 999px;
  font-size: 14px;
  color: var(--text-sub);
  white-space: nowrap;
  transition: background 0.2s, color 0.2s;
}

.main-nav__link:hover {
  color: var(--primary);
  background: var(--primary-light);
}

.main-nav__link.is-active {
  color: var(--primary);
  background: var(--primary-light);
  font-weight: 600;
}

.user-area {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-shrink: 0;
}

.user-chip {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 4px 10px 4px 4px;
  border-radius: 999px;
  border: 1px solid var(--border);
}

.user-chip__avatar {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  object-fit: cover;
}

.user-chip__avatar--fallback {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: var(--primary-light);
  color: var(--primary);
  font-weight: 700;
}

.user-chip__name {
  font-size: 13px;
  color: var(--text);
  max-width: 96px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.app-main {
  flex: 1;
  width: 100%;
  max-width: var(--page-width);
  margin: 0 auto;
  padding: 24px 20px 48px;
  box-sizing: border-box;
}

.app-footer {
  border-top: 1px solid var(--border);
  background: #fff;
}

.app-footer__inner {
  max-width: var(--page-width);
  margin: 0 auto;
  padding: 20px;
  display: flex;
  justify-content: space-between;
  gap: 12px;
  font-size: 12px;
  color: var(--text-sub);
}

.app-footer__meta {
  color: var(--text-light);
}

@media (max-width: 900px) {
  .app-header__inner {
    height: auto;
    padding: 10px 14px;
    flex-wrap: wrap;
    gap: 10px;
  }

  .main-nav {
    order: 3;
    width: 100%;
    flex: none;
  }

  .user-area {
    margin-left: auto;
  }

  .app-main {
    padding: 16px 14px 32px;
  }

  .app-footer__inner {
    flex-direction: column;
    align-items: flex-start;
  }
}
</style>
