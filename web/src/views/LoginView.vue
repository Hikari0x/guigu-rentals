<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { sendSmsCode } from '@/api/user'
import { toast } from '@/lib/toast'
import { useAuthStore } from '@/stores/auth'
import { useFavoritesStore } from '@/stores/favorites'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const favorites = useFavoritesStore()

const phone = ref('')
const code = ref('')
const seconds = ref(0)
const sending = ref(false)
const submitting = ref(false)
const demoCode = ref('')
let timer = 0

const phoneValid = computed(() => /^1\d{10}$/.test(phone.value))
const canSubmit = computed(() => phoneValid.value && code.value.length >= 4 && !submitting.value)
const redirect = computed(() => (typeof route.query.redirect === 'string' ? route.query.redirect : '/'))

function startCountdown(): void {
  seconds.value = 60
  window.clearInterval(timer)
  timer = window.setInterval(() => {
    seconds.value -= 1
    if (seconds.value <= 0) {
      window.clearInterval(timer)
      seconds.value = 0
    }
  }, 1000)
}

async function sendCode(): Promise<void> {
  if (!phoneValid.value) {
    toast('请输入 11 位手机号', 'error')
    return
  }
  if (seconds.value > 0 || sending.value) {
    return
  }
  sending.value = true
  try {
    demoCode.value = await sendSmsCode(phone.value)
    startCountdown()
    toast('验证码已发送', 'success')
  } catch (e) {
    toast(e instanceof Error ? e.message : '验证码发送失败', 'error')
  } finally {
    sending.value = false
  }
}

function fillDemoCode(): void {
  code.value = demoCode.value
}

async function submit(): Promise<void> {
  if (!phoneValid.value) {
    toast('请输入 11 位手机号', 'error')
    return
  }
  if (!code.value) {
    toast('请输入验证码', 'error')
    return
  }
  submitting.value = true
  try {
    await auth.login(phone.value, code.value)
    await favorites.reload().catch(() => undefined)
    toast('登录成功', 'success')
    await router.replace(redirect.value)
  } catch (e) {
    toast(e instanceof Error ? e.message : '登录失败', 'error')
  } finally {
    submitting.value = false
  }
}

onBeforeUnmount(() => {
  window.clearInterval(timer)
})
</script>

<template>
  <div class="login">
    <section class="login__visual">
      <p class="login__eyebrow">SILICON VALLEY RENTALS</p>
      <h1 class="login__title">登录硅谷租房</h1>
      <p class="login__desc">收藏房源、预约看房、发布出租信息，一站式管理你的租住生活。</p>
      <ul class="login__points">
        <li>真实在架房源，随时在线预约</li>
        <li>收藏与浏览记录跨设备同步</li>
        <li>房东可自主发布与管理房源</li>
      </ul>
    </section>

    <section class="login__form card">
      <h2 class="login__form-title">手机号登录 / 注册</h2>
      <p class="login__form-sub">未注册的手机号验证后将自动创建账号</p>

      <form class="login__fields" @submit.prevent="submit">
        <label class="field">
          <span class="field__label">手机号</span>
          <input
            v-model.trim="phone"
            class="input"
            type="tel"
            inputmode="numeric"
            maxlength="11"
            placeholder="请输入 11 位手机号"
            autocomplete="tel"
          />
        </label>

        <label class="field">
          <span class="field__label">验证码</span>
          <div class="login__code-row">
            <input
              v-model.trim="code"
              class="input"
              type="text"
              inputmode="numeric"
              maxlength="6"
              placeholder="请输入验证码"
              autocomplete="one-time-code"
            />
            <button
              type="button"
              class="btn btn--ghost login__code-btn"
              :disabled="seconds > 0 || sending"
              @click="sendCode"
            >
              {{ seconds > 0 ? `${seconds}s 后重发` : sending ? '发送中...' : '获取验证码' }}
            </button>
          </div>
        </label>

        <div v-if="demoCode" class="login__demo">
          <span>演示环境验证码：<strong>{{ demoCode }}</strong></span>
          <button type="button" class="login__demo-btn" @click="fillDemoCode">自动填入</button>
        </div>

        <button type="submit" class="btn btn--primary btn--block login__submit" :disabled="!canSubmit">
          {{ submitting ? '登录中...' : '登录 / 注册' }}
        </button>
      </form>

      <p class="login__hint">登录即表示同意《用户协议》与《隐私政策》</p>
    </section>
  </div>
</template>

<style scoped>
.login {
  display: grid;
  grid-template-columns: 1.1fr 0.9fr;
  gap: 32px;
  align-items: stretch;
  min-height: 520px;
}

.login__visual {
  border-radius: var(--radius-lg);
  padding: 52px 44px;
  color: #fff;
  background: linear-gradient(150deg, #25b79a 0%, #128773 70%, #0b6b5b 100%);
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.login__eyebrow {
  font-size: 12px;
  letter-spacing: 3px;
  opacity: 0.7;
}

.login__title {
  font-size: 34px;
  font-weight: 700;
  margin-top: 14px;
}

.login__desc {
  margin-top: 12px;
  font-size: 14px;
  opacity: 0.88;
  max-width: 360px;
}

.login__points {
  margin: 30px 0 0;
  padding: 0;
  list-style: none;
  display: flex;
  flex-direction: column;
  gap: 10px;
  font-size: 13px;
  opacity: 0.9;
}

.login__points li::before {
  content: '·';
  margin-right: 8px;
  font-weight: 700;
}

.login__form {
  padding: 40px 36px;
  display: flex;
  flex-direction: column;
  justify-content: center;
}

.login__form-title {
  font-size: 22px;
  font-weight: 700;
}

.login__form-sub {
  margin-top: 6px;
  font-size: 13px;
  color: var(--text-sub);
}

.login__fields {
  margin-top: 26px;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.login__code-row {
  display: flex;
  gap: 8px;
}

.login__code-btn {
  flex-shrink: 0;
  height: 42px;
}

.login__demo {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 10px 12px;
  border-radius: var(--radius-sm);
  background: var(--primary-light);
  color: var(--primary);
  font-size: 13px;
}

.login__demo-btn {
  border: none;
  background: transparent;
  color: var(--primary);
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}

.login__submit {
  height: 46px;
  margin-top: 6px;
}

.login__hint {
  margin-top: 18px;
  font-size: 12px;
  color: var(--text-light);
  text-align: center;
}

@media (max-width: 860px) {
  .login {
    grid-template-columns: 1fr;
    min-height: 0;
  }

  .login__visual {
    padding: 32px 24px;
  }

  .login__title {
    font-size: 26px;
  }

  .login__points {
    display: none;
  }

  .login__form {
    padding: 26px 20px;
  }
}
</style>
