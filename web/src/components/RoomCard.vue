<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { assetUrl } from '@/api/http'
import type { RoomCard } from '@/api/types'

const props = defineProps<{ card: RoomCard }>()

const imageFailed = ref(false)

const cover = computed(() => assetUrl(props.card.housePicture[0] ?? ''))

const activityText = computed(() => props.card.activity?.['#text'] ?? '')

function onImageError(): void {
  imageFailed.value = true
}
</script>

<template>
  <RouterLink :to="`/house/${card.id}`" class="room-card">
    <div class="room-card__media">
      <img
        v-if="cover && !imageFailed"
        :src="cover"
        :alt="card.houseTitle"
        loading="lazy"
        @error="onImageError"
      />
      <div v-else class="room-card__media-fallback">
        <span>暂无图片</span>
      </div>
      <span v-if="activityText" class="room-card__activity">{{ activityText }}</span>
    </div>

    <div class="room-card__body">
      <h3 class="room-card__title">{{ card.houseTitle }}</h3>
      <p class="room-card__address">{{ card.address }}</p>
      <div v-if="card.tags.length" class="room-card__tags">
        <span v-for="tag in card.tags.slice(0, 3)" :key="tag.name" class="room-card__tag">{{ tag.name }}</span>
      </div>
      <div class="room-card__footer">
        <span class="price">{{ card.rentPriceListing }}</span>
        <span class="room-card__unit">{{ card.rentPriceUnit }}</span>
        <span class="room-card__area">{{ card.rentArea }}</span>
      </div>
    </div>
  </RouterLink>
</template>

<style scoped>
.room-card {
  display: flex;
  flex-direction: column;
  background: #fff;
  border-radius: var(--radius);
  border: 1px solid var(--border);
  overflow: hidden;
  transition: transform 0.2s, box-shadow 0.2s;
}

.room-card:hover {
  transform: translateY(-3px);
  box-shadow: var(--shadow-hover);
}

.room-card__media {
  position: relative;
  aspect-ratio: 3 / 2;
  background: #eef0f2;
  overflow: hidden;
}

.room-card__media img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  transition: transform 0.35s;
}

.room-card:hover .room-card__media img {
  transform: scale(1.04);
}

.room-card__media-fallback {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  color: var(--text-light);
  font-size: 12px;
  background: repeating-linear-gradient(45deg, #f2f4f5, #f2f4f5 10px, #fafbfb 10px, #fafbfb 20px);
}

.room-card__activity {
  position: absolute;
  left: 10px;
  bottom: 10px;
  padding: 2px 8px;
  border-radius: 4px;
  background: rgba(0, 0, 0, 0.55);
  color: #fff;
  font-size: 12px;
}

.room-card__body {
  padding: 12px 14px 14px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}

.room-card__title {
  font-size: 15px;
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.room-card__address {
  font-size: 12px;
  color: var(--text-sub);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.room-card__tags {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.room-card__tag {
  padding: 1px 7px;
  border-radius: 4px;
  font-size: 11px;
  color: var(--primary);
  background: var(--primary-light);
}

.room-card__footer {
  display: flex;
  align-items: baseline;
  gap: 4px;
  margin-top: 2px;
}

.room-card__footer .price {
  font-size: 18px;
}

.room-card__unit {
  font-size: 12px;
  color: var(--text-sub);
}

.room-card__area {
  margin-left: auto;
  font-size: 12px;
  color: var(--text-sub);
}
</style>
