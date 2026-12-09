<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
const q = ref(''), router = useRouter()
const go = () => router.push({ path: '/tickets', query: { q: q.value } })
</script>
<template>
  <section class="hero"><small>WELCOME TO THE NIMC IT HELP DESK</small>
    <h1>Fast, Reliable ICT Support for Every NIMC Office</h1>
    <div class="search"><input v-model="q" placeholder="Search your tickets…" @keyup.enter="go"><button @click="go">🔍</button></div></section>
  <h2>Most Requested IT Services</h2>
  <div class="grid">
    <router-link class="svc" to="/new"><h3>Submit a Ticket</h3><p class="mut">Report hardware, software, network, printer, email or password problems.</p><span>Get Started →</span></router-link>
    <router-link class="svc" to="/tickets"><h3>Track My Tickets</h3><p class="mut">See status updates and chat with your support officer.</p><span>View Tickets →</span></router-link>
    <a class="svc" href="https://nimc.gov.ng/faqs"><h3>Help &amp; FAQs</h3><p class="mut">Troubleshooting guides and common answers.</p><span>Read More →</span></a>
  </div>
  <div class="card" style="margin-top:28px"><h3>Our Mandate</h3><p class="mut">The National Identity Management Commission, established by the NIMC Act, manages Nigeria’s National Identity Database. This portal keeps the ICT systems behind that mission running across all offices.</p></div>
</template>
