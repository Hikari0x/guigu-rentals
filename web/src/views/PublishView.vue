<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { fetchCities, fetchDistricts, fetchProvinces } from '@/api/region'
import { fetchMyHouses, publishHouse, updateHouse } from '@/api/house'
import type { City, District, Province, PublishHouseForm } from '@/api/types'
import { toast } from '@/lib/toast'

const route = useRoute()
const router = useRouter()

const editId = computed(() => (typeof route.query.id === 'string' ? route.query.id : ''))
const isEdit = computed(() => editId.value !== '')

const form = reactive({
  houseTitle: '',
  address: '',
  rentArea: '',
  areaValue: '',
  rentPrice: '',
  provinceCode: '',
  cityCode: '',
  districtCode: '',
  paymentType: '月付',
  tagsText: '近地铁,随时入住',
  picturesText: ''
})

const payOptions = ['月付', '季付', '半年付', '年付']
const provinces = ref<Province[]>([])
const cities = ref<City[]>([])
const districts = ref<District[]>([])
const submitting = ref(false)
const loading = ref(false)

const cityDisabled = computed(() => !form.provinceCode)
const districtDisabled = computed(() => !form.cityCode)

async function loadProvinces(): Promise<void> {
  try {
    provinces.value = await fetchProvinces()
  } catch {
    provinces.value = []
  }
}

async function onProvinceChange(): Promise<void> {
  form.cityCode = ''
  form.districtCode = ''
  cities.value = []
  districts.value = []
  if (form.provinceCode) {
    try {
      cities.value = await fetchCities(form.provinceCode)
    } catch {
      cities.value = []
    }
  }
}

async function onCityChange(): Promise<void> {
  form.districtCode = ''
  districts.value = []
  if (form.cityCode) {
    try {
      districts.value = await fetchDistricts(form.cityCode)
    } catch {
      districts.value = []
    }
  }
}

async function fillFromRecord(): Promise<void> {
  loading.value = true
  try {
    const result = await fetchMyHouses(1, 100)
    const record = result.records.find((item) => item.id === editId.value)
    if (!record) {
      toast('未找到要编辑的房源', 'error')
      return
    }
    form.houseTitle = record.houseTitle
    form.address = record.address
    form.rentArea = record.rentArea
    form.areaValue = String(record.areaValue)
    form.rentPrice = String(record.rentPrice)
    form.provinceCode = record.provinceCode
    form.cityCode = record.cityCode
    form.districtCode = record.districtCode
    form.paymentType = record.paymentType || '月付'
    form.tagsText = record.tags.map((tag) => tag.name).join(',')
    form.picturesText = record.housePicture.join('\n')

    if (form.provinceCode) {
      cities.value = await fetchCities(form.provinceCode)
    }
    if (form.cityCode) {
      districts.value = await fetchDistricts(form.cityCode)
    }
  } catch (e) {
    toast(e instanceof Error ? e.message : '房源加载失败', 'error')
  } finally {
    loading.value = false
  }
}

function parseTags(): string[] {
  return form.tagsText
    .split(/[,，、\n]/)
    .map((item) => item.trim())
    .filter((item) => item !== '')
}

function parsePictures(): string[] {
  return form.picturesText
    .split(/\n/)
    .map((item) => item.trim())
    .filter((item) => item !== '')
}

function validate(): string {
  if (!form.houseTitle.trim()) {
    return '请输入房源标题'
  }
  if (!form.address.trim()) {
    return '请输入小区 / 地址'
  }
  const areaValue = Number(form.areaValue)
  if (!areaValue || areaValue <= 0) {
    return '请输入有效的面积'
  }
  const rentPrice = Number(form.rentPrice)
  if (!rentPrice || rentPrice <= 0) {
    return '请输入有效的月租金'
  }
  if (!form.provinceCode || !form.cityCode || !form.districtCode) {
    return '请选择省 / 市 / 区'
  }
  return ''
}

async function submit(): Promise<void> {
  const message = validate()
  if (message) {
    toast(message, 'error')
    return
  }
  const payload: PublishHouseForm = {
    houseTitle: form.houseTitle.trim(),
    address: form.address.trim(),
    rentArea: form.rentArea.trim() || `${Number(form.areaValue)}㎡`,
    areaValue: Number(form.areaValue),
    rentPrice: Number(form.rentPrice),
    provinceCode: form.provinceCode,
    cityCode: form.cityCode,
    districtCode: form.districtCode,
    paymentType: form.paymentType,
    tags: parseTags(),
    housePicture: parsePictures()
  }

  submitting.value = true
  try {
    if (isEdit.value) {
      await updateHouse(editId.value, payload)
      toast('房源已更新', 'success')
    } else {
      await publishHouse(payload)
      toast('发布成功', 'success')
    }
    await router.push('/my-houses')
  } catch (e) {
    toast(e instanceof Error ? e.message : '提交失败', 'error')
  } finally {
    submitting.value = false
  }
}

onMounted(async () => {
  await loadProvinces()
  if (isEdit.value) {
    await fillFromRecord()
  }
})
</script>

<template>
  <div class="publish">
    <h1 class="page-title">{{ isEdit ? '编辑房源' : '发布房源' }}</h1>
    <p class="page-subtitle">填写真实信息，帮助租客快速了解你的房源</p>

    <div v-if="loading" class="page-loading">
      <span class="spinner"></span>
      房源加载中...
    </div>

    <form v-else class="publish__form card" @submit.prevent="submit">
      <div class="publish__grid">
        <label class="field publish__full">
          <span class="field__label">房源标题 *</span>
          <input v-model="form.houseTitle" class="input" maxlength="60" placeholder="如：望京 SOHO 旁精装主卧" />
        </label>

        <label class="field publish__full">
          <span class="field__label">小区 / 地址 *</span>
          <input v-model="form.address" class="input" maxlength="80" placeholder="如：朝阳区望京西园四区" />
        </label>

        <label class="field">
          <span class="field__label">省份 *</span>
          <select v-model="form.provinceCode" class="select" aria-label="省份" @change="onProvinceChange">
            <option value="">请选择省份</option>
            <option v-for="item in provinces" :key="item.code" :value="item.code">{{ item.name }}</option>
          </select>
        </label>

        <label class="field">
          <span class="field__label">城市 *</span>
          <select v-model="form.cityCode" class="select" aria-label="城市" :disabled="cityDisabled" @change="onCityChange">
            <option value="">请选择城市</option>
            <option v-for="item in cities" :key="item.code" :value="item.code">{{ item.name }}</option>
          </select>
        </label>

        <label class="field">
          <span class="field__label">区县 *</span>
          <select v-model="form.districtCode" class="select" aria-label="区县" :disabled="districtDisabled">
            <option value="">请选择区县</option>
            <option v-for="item in districts" :key="item.code" :value="item.code">{{ item.name }}</option>
          </select>
        </label>

        <label class="field">
          <span class="field__label">面积（㎡）*</span>
          <input v-model="form.areaValue" class="input" type="number" min="1" placeholder="如：18" />
        </label>

        <label class="field">
          <span class="field__label">月租金（元）*</span>
          <input v-model="form.rentPrice" class="input" type="number" min="1" placeholder="如：2600" />
        </label>

        <label class="field">
          <span class="field__label">面积展示文案</span>
          <input v-model="form.rentArea" class="input" placeholder="留空自动生成，如 18㎡" />
        </label>

        <label class="field">
          <span class="field__label">付款方式</span>
          <select v-model="form.paymentType" class="select" aria-label="付款方式">
            <option v-for="item in payOptions" :key="item" :value="item">{{ item }}</option>
          </select>
        </label>

        <label class="field publish__full">
          <span class="field__label">标签（逗号分隔）</span>
          <input v-model="form.tagsText" class="input" placeholder="近地铁,随时入住,精装修" />
        </label>

        <label class="field publish__full">
          <span class="field__label">图片 URL（一行一个，留空使用默认图）</span>
          <textarea
            v-model="form.picturesText"
            class="textarea"
            placeholder="https://example.com/house-1.jpg"
          ></textarea>
        </label>
      </div>

      <div class="publish__actions">
        <button type="button" class="btn btn--ghost" @click="router.back()">取消</button>
        <button type="submit" class="btn btn--primary" :disabled="submitting">
          {{ submitting ? '提交中...' : isEdit ? '保存修改' : '确认发布' }}
        </button>
      </div>
    </form>
  </div>
</template>

<style scoped>
.publish__form {
  padding: 24px;
  max-width: 860px;
}

.publish__grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 16px;
}

.publish__full {
  grid-column: 1 / -1;
}

.publish__actions {
  margin-top: 24px;
  padding-top: 18px;
  border-top: 1px solid var(--border);
  display: flex;
  justify-content: flex-end;
  gap: 10px;
}

@media (max-width: 700px) {
  .publish__form {
    padding: 18px;
  }

  .publish__grid {
    grid-template-columns: 1fr;
  }
}
</style>
