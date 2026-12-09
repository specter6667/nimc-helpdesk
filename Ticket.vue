<script setup>
import { ref, onMounted, onUnmounted } from 'vue'
import { useRoute } from 'vue-router'
import { supabase } from '../supabase'
const id = useRoute().params.id, t = ref(null), comments = ref([]), files = ref([]), officers = ref([]), body = ref(''), internal = ref(false), me = ref(null), isSup = ref(false), ch = ref(null)
const statuses = ['open', 'assigned', 'in_progress', 'pending', 'escalated', 'resolved', 'closed']
async function load() {
  t.value = (await supabase.from('tickets').select('*, categories(name), requester:profiles!tickets_requester_id_fkey(full_name,email)').eq('id', id).single()).data
  comments.value = (await supabase.from('comments').select('*, author:profiles(full_name,email)').eq('ticket_id', id).order('created_at')).data ?? []
  const a = (await supabase.from('attachments').select('*').eq('ticket_id', id)).data ?? []
  files.value = await Promise.all(a.map(async x => ({ ...x, url: (await supabase.storage.from('attachments').createSignedUrl(x.path, 300)).data?.signedUrl })))
}
onMounted(async () => {
  me.value = (await supabase.auth.getUser()).data.user
  const p = (await supabase.from('profiles').select('role').eq('id', me.value.id).single()).data
  isSup.value = ['officer', 'admin', 'super_admin'].includes(p?.role)
  if (isSup.value) officers.value = (await supabase.from('profiles').select('id,full_name,email').in('role', ['officer', 'admin', 'super_admin'])).data ?? []
  await load()
  ch.value = supabase.channel('t-' + id).on('postgres_changes', { event: '*', schema: 'public', table: 'comments', filter: `ticket_id=eq.${id}` }, load).on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'tickets', filter: `id=eq.${id}` }, load).subscribe()
})
onUnmounted(() => ch.value && supabase.removeChannel(ch.value))
async function send() { if (!body.value.trim()) return; await supabase.from('comments').insert({ ticket_id: id, body: body.value, internal: internal.value }); body.value = ''; load() }
async function upd(patch) { await supabase.from('tickets').update(patch).eq('id', id); load() }
const setAssignee = v => upd({ assignee_id: v || null, status: v && t.value.status === 'open' ? 'assigned' : t.value.status })
</script>
<template>
  <div v-if="t"><div class="card"><h2>#{{ t.ticket_no }} {{ t.title }}</h2>
    <p><span class="pill">{{ t.status }}</span> <span class="pill">{{ t.priority }}</span> <span class="pill">{{ t.categories?.name }}</span> <span class="mut">by {{ t.requester?.full_name || t.requester?.email }}</span></p>
    <p style="white-space:pre-wrap">{{ t.description }}</p>
    <p v-for="f in files" :key="f.id">📎 <a :href="f.url" target="_blank">{{ f.name }}</a></p>
    <div v-if="isSup"><label>Status</label><select :value="t.status" @change="upd({ status: $event.target.value })"><option v-for="s in statuses" :key="s">{{ s }}</option></select>
      <label>Assigned to</label><select :value="t.assignee_id||''" @change="setAssignee($event.target.value)"><option value="">Unassigned</option><option v-for="o in officers" :key="o.id" :value="o.id">{{ o.full_name || o.email }}</option></select>
      <button class="btn" @click="upd({ status: 'escalated' })">Escalate</button></div></div>
    <div class="card"><h3>Conversation</h3>
      <div v-for="c in comments" :key="c.id" class="card" :class="{ int: c.internal }"><b>{{ c.author?.full_name || c.author?.email }}</b> <span class="mut">{{ new Date(c.created_at).toLocaleString() }}</span> <span v-if="c.internal" class="pill">internal</span><br>{{ c.body }}</div>
      <textarea v-model="body" rows="3" placeholder="Write a reply…"></textarea>
      <label v-if="isSup"><input type="checkbox" v-model="internal" style="width:auto"> Internal note (hidden from staff)</label><br>
      <button class="btn" @click="send">Send</button></div></div>
  <p v-else class="mut">Loading…</p>
</template>
