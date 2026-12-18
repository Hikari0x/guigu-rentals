<script setup lang="ts">
defineProps<{ message: string }>()
const emit = defineEmits<{ retry: [] }>()
</script>

<template>
  <div class="error-state">
    <div class="error-state__icon">!</div>
    <p class="error-state__message">{{ message }}</p>
    <button type="button" class="btn btn--primary btn--sm" @click="emit('retry')">重新加载</button>
  </div>
</template>

<style scoped>
.error-state {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 10px;
  padding: 64px 16px;
  text-align: center;
}

.error-state__icon {
  width: 56px;
  height: 56px;
  border-radius: 50%;
  background: #fff4f3;
  color: var(--danger);
  font-size: 22px;
  font-weight: 700;
  display: flex;
  align-items: center;
  justify-content: center;
}

.error-state__message {
  font-size: 14px;
  color: var(--text-sub);
  max-width: 420px;
}
</style>
