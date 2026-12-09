<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from './supabase'
const router = useRouter(), user = ref(null), role = ref(''), unread = ref(0)
const fmt = () => new Date().toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric' })
const today = ref(fmt())
setInterval(() => { today.value = fmt() }, 60000)
async function load(session) {
  user.value = session?.user ?? null
  if (!user.value) { role.value = ''; unread.value = 0; return }
  const { data } = await supabase.from('profiles').select('role').eq('id', user.value.id).single()
  role.value = data?.role ?? 'staff'
  const { count } = await supabase.from('notifications').select('*', { count: 'exact', head: true }).eq('read', false)
  unread.value = count ?? 0
  supabase.channel('n-' + user.value.id).on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'notifications', filter: `user_id=eq.${user.value.id}` }, () => unread.value++).subscribe()
}
onMounted(() => { supabase.auth.getSession().then(({ data }) => load(data.session)); supabase.auth.onAuthStateChange((_e, s) => load(s)) })
async function out() { await supabase.auth.signOut(); router.push('/login') }
</script>
<template>
  <div class="bar"><span class="tick">🔔 NIMC Internal IT Help Desk: report ICT faults and track your requests</span><span>{{ today }}</span><span>TOLL FREE: 08000616462</span></div>
  <header>
    <router-link to="/" class="brand"><img src="/nimc-logo.jpeg" alt="NIMC"><span><b>National Identity Management Commission</b><i>-providing assured identity</i></span></router-link>
    <nav><router-link to="/">Home</router-link><router-link to="/tickets" v-if="user">{{ role==='staff' ? 'My Tickets' : 'Dashboard' }}</router-link><router-link to="/new" v-if="user">New Ticket</router-link>
      <span v-if="user" title="Unread notifications">🔔 {{ unread }}</span><button v-if="user" @click="out">Sign out</button><router-link v-else to="/login">Staff Login</router-link></nav>
  </header>
  <main><router-view /></main>
  <footer><div class="fcols">
    <div><h4>IT Help Desk</h4><router-link to="/new">Submit a ticket</router-link><router-link to="/tickets">Track tickets</router-link></div>
    <div><h4>Quick Links</h4><a href="https://nimc.gov.ng/faqs">FAQs</a><a href="https://nimc.gov.ng/fraud-alert">Fraud Alerts</a><a href="https://nimc.gov.ng/contact-us">Contact NIMC</a></div>
    <div><h4>About Us</h4><a href="https://nimc.gov.ng/about-nimc">NIMC Profile</a><a href="https://nimc.gov.ng/nimc-structure">NIMC Structure</a></div>
    <div><h4>Official Website</h4><a href="https://nimc.gov.ng">nimc.gov.ng</a></div></div>
    <div class="copy">© {{ new Date().getFullYear() }} NIMC · Internal staff use only · <a href="https://nimc.gov.ng/privacy-policy" style="display:inline">Privacy Policy</a></div></footer>
</template>
