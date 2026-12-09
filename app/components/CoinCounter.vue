<script setup lang="ts">
const props = withDefaults(defineProps<{ link?: boolean }>(), { link: true })
const { account, userId } = usePixlorCoins()
const canOpenRecharge = computed(() => props.link)
const NuxtLink = resolveComponent('NuxtLink')
const route = useRoute()
const displayedBalance = computed(() => account.value?.balance ?? null)
const rechargeLink = computed(() => ({ path: '/coins', query: { from: route.path } }))
const gain = ref(0)
const animation = ref(0)
let hideGain: ReturnType<typeof setTimeout>

watch([userId, displayedBalance], ([owner, next], [previousOwner, previous]) => {
  if (owner !== previousOwner) {
    gain.value = 0
    clearTimeout(hideGain)
    return
  }
  if (next === null || previous === null || next <= previous) return

  gain.value = next - previous
  animation.value++
  clearTimeout(hideGain)
  hideGain = setTimeout(() => { gain.value = 0 }, 1300)
})

onBeforeUnmount(() => clearTimeout(hideGain))
</script>

<template>
  <component :is="canOpenRecharge ? NuxtLink : 'div'" :to="canOpenRecharge ? rechargeLink : undefined" class="coin-counter coin-counter-wrapper relative shrink-0">
    <span v-if="canOpenRecharge" class="sr-only">Recargar Pixlor Coins. </span>
    <span class="coin-wallet">
      <span class="coin-icon" aria-hidden="true">
        <img src="/images/official/upload/counter.webp" alt="" />
      </span>
      <span class="coin-total" role="status" aria-atomic="true">
        <template v-if="displayedBalance !== null">{{ displayedBalance }}<span class="sr-only"> Pixlor Coins</span></template>
        <template v-else><span aria-hidden="true">—</span><span class="sr-only">Saldo de Pixlor Coins no disponible</span></template>
      </span>
    </span>
    <span v-if="gain" :key="animation" class="coin-gain" aria-hidden="true">
      <span class="coin-icon"><img src="/images/official/upload/counter.webp" alt="" /></span>
      +{{ gain }}
    </span>
  </component>
</template>

<style scoped>
.coin-counter-wrapper { display: block; border-radius: .9rem; }
.coin-counter-wrapper[href]:hover .coin-wallet { border-color: #8fd7ff; }
.coin-wallet {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: .25rem;
  padding: .15rem .4rem .15rem .2rem;
  border: 2px solid #2475cf;
  border-radius: 999px;
  background: linear-gradient(145deg, #112e68, #041631);
  color: white;
  font-weight: 900;
  font-size: clamp(.8rem, 2.8vw, 1.2rem);
  font-variant-numeric: tabular-nums;
}
.coin-total { flex: 1; text-align: center; }
.coin-icon {
  display: inline-block;
  position: relative;
  flex: none;
  width: clamp(1.2rem, 3vw, 2rem);
  aspect-ratio: 1;
  border-radius: 50%;
  overflow: hidden;
}
.coin-icon img {
  position: absolute;
  width: 326%;
  max-width: none;
  left: -33%;
  top: -16%;
}
.coin-gain {
  position: absolute;
  top: calc(100% + .25rem);
  right: .15rem;
  z-index: 5;
  display: flex;
  align-items: center;
  gap: .3rem;
  width: max-content;
  padding: .2rem .5rem;
  border-radius: 999px;
  background: #101b51;
  color: #ffe66f;
  font-weight: 900;
  animation: pixlor-coin-gain 1.3s ease-out both;
}
@keyframes pixlor-coin-gain {
  0% { opacity: 0; transform: translateY(.5rem) scale(.8); }
  22%, 75% { opacity: 1; transform: translateY(0) scale(1); }
  100% { opacity: 0; transform: translateY(-.6rem); }
}
@media (prefers-reduced-motion: reduce) {
  .coin-gain { animation: none; }
}
</style>
