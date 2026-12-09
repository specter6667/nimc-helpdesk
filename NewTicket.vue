<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../supabase'
const router = useRouter(), cats = ref([]), f = ref({ title: '', description: '', category_id: null, priority: 'medium' }), files = ref([]), err = ref(''), busy = ref(false)
onMounted(async () => { cats.value = (await supabase.from('categories').select('*').order('name')).data ?? []; f.value.category_id = cats.value[0]?.id })
async function submit() {
  err.value = ''; busy.value = true
  const { data, error } = await supabase.from('tickets').insert(f.value).select().single()
  if (error) { busy.value = false; return (err.value = error.message) }
  for (const file of files.value) {
    const path = `${data.id}/${Date.now()}-${file.name.replace(/[^\w.-]/g, '_')}`
    const up = await supabase.storage.from('attachments').upload(path, file)
    if (!up.error) await supabase.from('attachments').insert({ ticket_id: data.id, path, name: file.name })
  }
  router.push('/ticket/' + data.id)
}
</script>
<template>
  <div class="card"><h2>Submit an IT request</h2>
    <label>Title</label><input v-model="f.title" maxlength="150">
    <label>Category</label><select v-model="f.category_id"><option v-for="c in cats" :key="c.id" :value="c.id">{{ c.name }}</option></select>
    <label>Priority</label><select v-model="f.priority"><option>low</option><option>medium</option><option>high</option><option>critical</option></select>
    <label>Describe the problem</label><textarea v-model="f.description" rows="6"></textarea>
    <label>Attachments</label><input type="file" multiple @change="files=[...$event.target.files]">
    <button class="btn" :disabled="busy||!f.title||!f.description" @click="submit">Submit ticket</button><p class="err">{{ err }}</p>
  </div>
</template>
