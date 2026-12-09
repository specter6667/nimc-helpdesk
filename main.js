import { createApp } from 'vue'
import { createRouter, createWebHistory } from 'vue-router'
import { supabase } from './supabase'
import App from './App.vue'
import './style.css'
const router = createRouter({ history: createWebHistory(), routes: [
  { path: '/login', component: () => import('./views/Login.vue') },
  { path: '/', component: () => import('./views/Home.vue') },
  { path: '/tickets', component: () => import('./views/Dashboard.vue'), meta: { auth: true } },
  { path: '/new', component: () => import('./views/NewTicket.vue'), meta: { auth: true } },
  { path: '/ticket/:id', component: () => import('./views/Ticket.vue'), meta: { auth: true } },
]})
router.beforeEach(async (to) => {
  const { data } = await supabase.auth.getSession()
  if (to.meta.auth && !data.session) return '/login'
})
createApp(App).use(router).mount('#app')
