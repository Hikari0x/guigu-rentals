import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'
import { useAuthStore } from './stores/auth'
import { useFavoritesStore } from './stores/favorites'
import { toast } from './lib/toast'
import './styles/global.css'

const app = createApp(App)
app.use(createPinia())
app.use(router)

const auth = useAuthStore()
const favorites = useFavoritesStore()

window.addEventListener('app:unauthorized', () => {
  auth.logout()
  favorites.clear()
  if (router.currentRoute.value.name !== 'login') {
    toast('登录已过期，请重新登录', 'error')
    void router.push({ name: 'login', query: { redirect: router.currentRoute.value.fullPath } })
  }
})

if (auth.isLoggedIn) {
  favorites.reload().catch(() => undefined)
}

app.mount('#app')
