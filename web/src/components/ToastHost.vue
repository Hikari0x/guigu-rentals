<script setup lang="ts">
import { useToastState } from '@/lib/toast'

const state = useToastState()
</script>

<template>
  <div class="toast-host">
    <TransitionGroup name="toast">
      <div
        v-for="item in state.items"
        :key="item.id"
        class="toast"
        :class="`toast--${item.type}`"
      >
        {{ item.message }}
      </div>
    </TransitionGroup>
  </div>
</template>

<style scoped>
.toast-host {
  position: fixed;
  top: 80px;
  left: 50%;
  transform: translateX(-50%);
  z-index: 100;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 8px;
  pointer-events: none;
}

.toast {
  padding: 10px 18px;
  border-radius: 999px;
  background: rgba(51, 51, 51, 0.92);
  color: #fff;
  font-size: 13px;
  box-shadow: var(--shadow);
  max-width: 80vw;
}

.toast--success {
  background: rgba(37, 183, 154, 0.95);
}

.toast--error {
  background: rgba(229, 77, 66, 0.95);
}

.toast-enter-active,
.toast-leave-active {
  transition: opacity 0.25s, transform 0.25s;
}

.toast-enter-from,
.toast-leave-to {
  opacity: 0;
  transform: translateY(-8px);
}
</style>
