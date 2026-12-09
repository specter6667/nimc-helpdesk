<script setup>
import { ref, onMounted, onUnmounted, computed } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '../supabase'
const route = useRoute()
const tickets = ref([]), filter = ref(''), ch = ref(null)
const load = async () => { tickets.value = (await supabase.from('tickets').select('*, categories(name), requester:profiles!tickets_requester_id_fkey(full_name,email)').order('created_at', { ascending: false })).data ?? [] }
onMounted(() => { load(); ch.value = supabase.channel('tk').on('postgres_changes', { event: '*', schema: 'public', table: 'tickets' }, load).subscribe() })
onUnmounted(() => ch.value && supabase.removeChannel(ch.value))
const shown = computed(() => tickets.value.filter(t => (!filter.value || t.status === filter.value) && (!route.query.q || t.title.toLowerCase().includes(String(route.query.q).toLowerCase()))))
const count = s => tickets.value.filter(t => t.status === s).length
const hrs = computed(() => { const r = tickets.value.filter(t => t.resolved_at); return r.length ? (r.reduce((a, t) => a + (new Date(t.resolved_at) - new Date(t.created_at)), 0) / r.length / 36e5).toFixed(1) : '–' })
const statuses = ['open', 'assigned', 'in_progress', 'pending', 'escalated', 'resolved', 'closed']
</script>
<template>
  <div class="stats"><div class="card"><b>{{ tickets.length }}</b>Total</div><div class="card"><b>{{ count('open') }}</b>Open</div>
    <div class="card"><b>{{ count('in_progress') }}</b>In progress</div><div class="card"><b>{{ count('escalated') }}</b>Escalated</div>
    <div class="card"><b>{{ hrs }}</b>Avg hrs to resolve</div></div>
  <div class="card"><select v-model="filter" style="width:auto"><option value="">All statuses</option><option v-for="s in statuses" :key="s">{{ s }}</option></select>
    <table><tr><th>#</th><th>Title</th><th>Category</th><th>Priority</th><th>Status</th><th>From</th></tr>
      <tr v-for="t in shown" :key="t.id"><td>{{ t.ticket_no }}</td><td><router-link :to="'/ticket/'+t.id">{{ t.title }}</router-link></td><td>{{ t.categories?.name }}</td>
        <td><span class="pill">{{ t.priority }}</span></td><td><span class="pill">{{ t.status }}</span></td><td>{{ t.requester?.full_name || t.requester?.email }}</td></tr></table>
    <p v-if="!shown.length" class="mut">No tickets yet.</p></div>
</template>
