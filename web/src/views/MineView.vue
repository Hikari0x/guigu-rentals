<script setup lang="ts">
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useFavoritesStore } from '@/stores/favorites'
import { toast } from '@/lib/toast'

const auth = useAuthStore()
const favorites = useFavoritesStore()
const router = useRouter()

const menus = [
  { label: '我的预约', desc: '查看看房安排与状态', to: '/reservations' },
  { label: '我的收藏', desc: '已收藏的心仪房源', to: '/favorites' },
  { label: '浏览历史', desc: '最近看过的房源', to: '/history' },
  { label: '我的发布', desc: '管理我发布的房源', to: '/my-houses' }
]

async function logout(): Promise<void> {
  auth.logout()
  favorites.clear()
  toast('已退出登录', 'success')
  await router.push('/')
}
</script>

<template>
  <div>
    <section class="profile card">
      <div class="profile__avatar">
        <img v-if="auth.user?.avatar" :src="auth.user.avatar" alt="" />
        <span v-else>{{ auth.nickname.slice(0, 1) }}</span>
      </div>
      <div class="profile__info">
        <h1 class="profile__name">{{ auth.nickname }}</h1>
        <p class="profile__meta">ID：{{ auth.user?.id ?? '-' }} · 手机号已验证</p>
      </div>
      <RouterLink to="/publish" class="btn btn--primary btn--sm">发布房源</RouterLink>
    </section>

    <section class="menu-grid">
      <RouterLink v-for="item in menus" :key="item.to" :to="item.to" class="menu-card card">
        <h2 class="menu-card__title">{{ item.label }}</h2>
        <p class="menu-card__desc">{{ item.desc }}</p>
        <span class="menu-card__arrow">→</span>
      </RouterLink>
    </section>

    <section class="account card">
      <h2 class="account__title">账号</h2>
      <div class="account__row">
        <span class="muted">登录状态</span>
        <span class="badge">已登录</span>
      </div>
      <div class="account__row">
        <span class="muted">昵称</span>
        <span>{{ auth.nickname }}</span>
      </div>
      <button type="button" class="btn btn--danger account__logout" @click="logout">退出登录</button>
    </section>
  </div>
</template>

<style scoped>
.profile {
  padding: 24px;
  display: flex;
  align-items: center;
  gap: 18px;
  background: linear-gradient(120deg, #ffffff 0%, #f2fbf8 100%);
}

.profile__avatar {
  width: 64px;
  height: 64px;
  border-radius: 50%;
  background: var(--primary-light);
  color: var(--primary);
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 24px;
  font-weight: 700;
  overflow: hidden;
  flex-shrink: 0;
}

.profile__avatar img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.profile__info {
  flex: 1;
  min-width: 0;
}

.profile__name {
  font-size: 22px;
  font-weight: 700;
}

.profile__meta {
  margin-top: 4px;
  font-size: 12px;
  color: var(--text-sub);
}

.menu-grid {
  margin-top: 18px;
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 14px;
}

.menu-card {
  position: relative;
  padding: 20px;
  transition: transform 0.2s, box-shadow 0.2s, border-color 0.2s;
}

.menu-card:hover {
  transform: translateY(-2px);
  border-color: var(--primary);
  box-shadow: var(--shadow);
}

.menu-card__title {
  font-size: 16px;
  font-weight: 600;
}

.menu-card__desc {
  margin-top: 6px;
  font-size: 12px;
  color: var(--text-sub);
}

.menu-card__arrow {
  position: absolute;
  right: 18px;
  top: 20px;
  color: var(--primary);
}

.account {
  margin-top: 18px;
  padding: 22px 24px;
  max-width: 520px;
}

.account__title {
  font-size: 16px;
  font-weight: 700;
  margin-bottom: 12px;
}

.account__row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 0;
  border-bottom: 1px dashed var(--border);
  font-size: 13px;
}

.account__logout {
  margin-top: 18px;
  width: 100%;
}

@media (max-width: 600px) {
  .profile {
    flex-wrap: wrap;
  }

  .profile .btn {
    width: 100%;
  }
}
</style>
