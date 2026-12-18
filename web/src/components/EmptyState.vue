<script setup lang="ts">
defineProps<{
  title?: string
  description?: string
}>()
</script>

<template>
  <div class="empty-state">
    <div class="empty-state__icon">空</div>
    <p class="empty-state__title">{{ title ?? '暂无数据' }}</p>
    <p v-if="description" class="empty-state__desc">{{ description }}</p>
    <slot />
  </div>
</template>

<style scoped>
.empty-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 72px 16px;
  text-align: center;
}

.empty-state__icon {
  width: 60px;
  height: 60px;
  border-radius: 50%;
  background: #fff;
  border: 1px solid var(--border);
  color: var(--text-light);
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 18px;
}

.empty-state__title {
  font-size: 15px;
  color: var(--text-sub);
  margin-top: 6px;
}

.empty-state__desc {
  font-size: 12px;
  color: var(--text-light);
}

.empty-state :deep(.btn) {
  margin-top: 10px;
}
</style>
