<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { supabase } from '../supabase'
const router = useRouter(), mode = ref('in'), email = ref(''), password = ref(''), name = ref(''), msg = ref(''), err = ref('')
async function go() {
  err.value = msg.value = ''
  if (mode.value === 'reset') {
    const { error } = await supabase.auth.resetPasswordForEmail(email.value, { redirectTo: location.origin })
    return error ? (err.value = error.message) : (msg.value = 'Password reset link sent.')
  }
  const r = mode.value === 'in' ? await supabase.auth.signInWithPassword({ email: email.value, password: password.value })
    : await supabase.auth.signUp({ email: email.value, password: password.value, options: { data: { full_name: name.value } } })
  if (r.error) return (err.value = r.error.message)
  if (mode.value === 'up' && !r.data.session) return (msg.value = 'Check your NIMC email to confirm your account.')
  router.push('/tickets')
}
</script>
<template>
  <div class="card" style="max-width:420px;margin:auto">
    <h2>{{ mode==='in' ? 'Staff Sign in' : mode==='up' ? 'Create staff account' : 'Reset password' }}</h2>
    <input v-if="mode==='up'" v-model="name" placeholder="Full name">
    <input v-model="email" type="email" placeholder="you@nimc.gov.ng">
    <input v-if="mode!=='reset'" v-model="password" type="password" placeholder="Password" @keyup.enter="go">
    <button class="btn" @click="go">Continue</button>
    <p class="err">{{ err }}</p><p>{{ msg }}</p>
    <p class="mut"><a href="#" @click.prevent="mode='in'">Sign in</a> · <a href="#" @click.prevent="mode='up'">Register</a> · <a href="#" @click.prevent="mode='reset'">Forgot password</a></p>
  </div>
</template>
