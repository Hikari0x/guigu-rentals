<script setup lang="ts">
defineProps<{ loading: boolean; hasMore: boolean }>()
</script>

<template>
  <div class="load-more">
    <template v-if="loading">
      <span class="spinner" aria-hidden="true"></span>
      <span>加载中...</span>
    </template>
    <span v-else-if="!hasMore">没有更多了</span>
  </div>
</template>

<style scoped>
.load-more {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 24px 0 8px;
  color: var(--text-sub);
  font-size: 12px;
}

.spinner {
  width: 16px;
  height: 16px;
  border-width: 2px;
}
</style>
