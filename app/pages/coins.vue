<script setup lang="ts">
import type { PixlorCoinBalance } from '~/composables/usePixlorCoins'

useHead({ title: 'Recarga tus Pixlor Coins' })
const route = useRoute()
const { whatsappNumber } = useRuntimeConfig().public
const whatsappDigits = typeof whatsappNumber === 'string' ? whatsappNumber.trim().replace(/[\s()-]/g, '').replace(/^\+/, '') : ''
const helpUrl = /^[1-9]\d{1,14}$/.test(whatsappDigits) ? `https://wa.me/${whatsappDigits}` : undefined
const { userId, applyBalance } = usePixlorCoins()
const { protocol, hostname } = useRequestURL()
const canUseCheckout = protocol === 'https:' || (import.meta.dev && ['localhost', '127.0.0.1', '[::1]'].includes(hostname))
const canCheckout = computed(() => Boolean(userId.value) && canUseCheckout)
const packages = [
  { coins: 60, price: 'S/ 14.90' },
  { coins: 150, price: 'S/ 34.90' },
  { coins: 300, price: 'S/ 64.90' },
] as const
type CoinPackage = typeof packages[number]
const selectedPackage = shallowRef<CoinPackage | null>(null)
const view = ref<'packages' | 'checkout' | 'success'>('packages')
const confirmOpen = ref(false)
const isPaying = ref(false)
const paymentError = ref('')
const viewHeading = ref<HTMLElement>()
let paymentTimer: ReturnType<typeof setTimeout> | undefined
let rechargeRequestId: string | undefined
const returnTo = computed(() => {
  const previous = route.query.from
  return previous === '/upload' || previous === '/profile' ? previous : '/store'
})

function choosePackage(pack: CoinPackage) {
  if (!canCheckout.value) return
  rechargeRequestId = undefined
  selectedPackage.value = pack
  confirmOpen.value = true
}

function cancelConfirmation() {
  confirmOpen.value = false
  selectedPackage.value = null
}

function goToCheckout() {
  if (!selectedPackage.value || !canCheckout.value) return
  confirmOpen.value = false
  paymentError.value = ''
  view.value = 'checkout'
}

function backToPackages() {
  if (isPaying.value) return
  view.value = 'packages'
  selectedPackage.value = null
}

function payWithCard() {
  const pack = selectedPackage.value
  const owner = userId.value
  if (!pack || isPaying.value || view.value !== 'checkout') return
  if (!owner || !canCheckout.value) {
    paymentError.value = 'La recarga no está disponible para esta sesión.'
    return
  }

  const supabase = useSupabase()
  const requestId = rechargeRequestId ??= crypto.randomUUID()
  isPaying.value = true
  paymentError.value = ''
  paymentTimer = setTimeout(async () => {
    try {
      if (userId.value !== owner) {
        paymentError.value = 'Vuelve a iniciar sesión para completar la recarga.'
        return
      }
      const { data, error } = await supabase.rpc('complete_pixlor_project_recharge', {
        p_coins: pack.coins,
        p_request_id: requestId,
      }).single<PixlorCoinBalance>()
      if (error || !data || data.user_id !== owner || userId.value !== owner) {
        paymentError.value = error?.message === 'pixlor_sign_in_required' || error?.code === '42501'
          ? 'Vuelve a iniciar sesión para completar la recarga.'
          : 'No pudimos completar la recarga. Inténtalo otra vez.'
        return
      }

      applyBalance(data)
      view.value = 'success'
    } catch {
      paymentError.value = 'No pudimos completar la recarga. Inténtalo otra vez.'
    } finally {
      isPaying.value = false
    }
  }, 1000)
}

watch(view, async () => {
  await nextTick()
  window.scrollTo(0, 0)
  viewHeading.value?.focus({ preventScroll: true })
})

onBeforeUnmount(() => clearTimeout(paymentTimer))
</script>

<template>
  <div class="recharge-screen">
    <header class="recharge-nav">
      <BackButton v-if="view !== 'checkout'" :to="view === 'success' ? '/store' : returnTo" label="Volver" />
      <button v-else type="button" class="back-button artwork-control" aria-label="Volver a los paquetes" :disabled="isPaying" @click="backToPackages">
        <img src="/images/official/navigation/back.webp" alt="" />
      </button>
      <PixlorLogo />
      <div class="recharge-nav-end">
        <CoinCounter :link="false" />
        <NavigationMenuButton />
      </div>
    </header>

    <template v-if="view === 'packages'">
      <div class="recharge-hero">
        <img class="recharge-team" src="/images/official/recharge/team.webp" alt="" />
        <h1 ref="viewHeading" class="recharge-heading" tabindex="-1">
          <img src="/images/official/recharge/recharge-title.webp" alt="¡Recarga tus Pixlor Coins!" />
        </h1>
      </div>
      <p class="recharge-subtitle"><img src="/images/official/recharge/recharge-subtitle.webp" alt="Elige tu paquete y sigue explorando" /></p>
      <p v-if="!userId" class="recharge-note">
        <NuxtLink to="/" class="underline">Inicia sesión</NuxtLink> para continuar con la recarga.
      </p>
      <p v-else-if="!canUseCheckout" class="recharge-note">Abre Pixlor con HTTPS para continuar con la recarga.</p>
      <section class="recharge-packages" aria-label="Paquetes de Pixlor Coins">
        <article v-for="pack in packages" :key="pack.coins" class="recharge-pack">
          <img v-if="pack.coins === 150" class="recharge-featured" src="/images/official/recharge/featured.webp" alt="Más elegido" />
          <h2 class="sr-only">{{ pack.coins }} Pixlor Coins · {{ pack.price }}</h2>
          <img :src="`/images/official/recharge/pack-${pack.coins}.webp`" alt="" />
          <ArtworkButton class="recharge-buy" asset="recharge/buy" :label="`Comprar ${pack.coins} Pixlor Coins por ${pack.price}`" :disabled="!canCheckout" @click="choosePackage(pack)" />
        </article>
      </section>
      <p class="recharge-note"><AppIcon name="lock" /> Tus Pixlor Coins se acreditarán al completar la compra.</p>
      <ArtworkButton v-if="helpUrl" asset="store/help" label="Hablar con el asistente Pixlor por WhatsApp" :to="helpUrl" target="_blank" class="recharge-help" />
    </template>

    <section v-else-if="view === 'checkout' && selectedPackage" class="recharge-panel recharge-checkout-panel">
      <img class="recharge-star" src="/images/official/recharge/star.webp" alt="" />
      <img class="recharge-checkout-mascot recharge-checkout-sophia" src="/images/official/desktop/success/bunny.webp" alt="" />
      <img class="recharge-checkout-mascot recharge-checkout-timi" src="/images/official/recharge/checkout-timi.webp" alt="" />
      <h1 ref="viewHeading" class="recharge-plaque" tabindex="-1">Finaliza tu compra</h1>
      <CoinDemoCheckout :key="selectedPackage.coins" :coins="selectedPackage.coins" :price="selectedPackage.price" :busy="isPaying" :error="paymentError" @back="backToPackages" @pay="payWithCard" />
    </section>

    <section v-else-if="selectedPackage" class="recharge-success">
      <img class="recharge-celebration" src="/images/official/recharge/team.webp" alt="" />
      <div class="recharge-panel recharge-success-panel">
        <img class="recharge-star" src="/images/official/recharge/star.webp" alt="" />
        <h1 ref="viewHeading" class="recharge-plaque" tabindex="-1">¡Compra realizada <em>con éxito!</em></h1>
        <div class="recharge-result" role="status">
          <img src="/images/official/recharge/coin-stack.webp" alt="" />
          <p>¡Tus <strong>{{ selectedPackage.coins }} Pixlor Coins</strong> ya están en tu cuenta!</p>
        </div>
        <p class="recharge-thanks">Gracias por seguir explorando con Pixlor.</p>
        <NuxtLink to="/store" class="recharge-action recharge-green">Volver a la tienda →</NuxtLink>
      </div>
    </section>

    <BrowserModal :open="confirmOpen" title-id="recharge-confirm-title" class="recharge-dialog" @close="cancelConfirmation">
      <template v-if="selectedPackage && confirmOpen">
        <img class="recharge-dialog-team" src="/images/official/recharge/team.webp" alt="" />
        <div class="recharge-panel recharge-confirm-panel">
          <img class="recharge-star" src="/images/official/recharge/star.webp" alt="" />
          <h2 id="recharge-confirm-title">¿Confirmas tu compra?</h2>
          <p>Estás a punto de adquirir:</p>
          <img class="recharge-summary" :src="`/images/official/recharge/summary-${selectedPackage.coins}.webp`" :alt="`${selectedPackage.coins} Pixlor Coins por ${selectedPackage.price}`" />
          <div class="recharge-confirm-actions">
            <ArtworkButton asset="recharge/confirm" label="Sí, confirmar compra" @click="goToCheckout" />
            <ArtworkButton asset="recharge/cancel" label="Cancelar" @click="cancelConfirmation" />
          </div>
          <p class="recharge-confirm-note">Tus Pixlor Coins se acreditarán en tu cuenta.</p>
        </div>
      </template>
    </BrowserModal>
  </div>
</template>

<style>
.recharge-screen { max-width: 75rem; margin: 0 auto; color: #0c154d; }
.recharge-nav { display: grid; grid-template-columns: minmax(2.3rem, 1fr) minmax(0, 2.45fr) minmax(6.7rem, 1fr); align-items: start; gap: .35rem; margin-bottom: .3rem; }
.recharge-nav .pixlor-logo { width: min(100%, 18rem); margin-top: -.25rem; }
.recharge-nav .back-button { width: clamp(2.25rem, 5vw, 3.7rem); }
.recharge-nav .navigation-menu-button { width: clamp(2rem, 4.5vw, 3.5rem); height: clamp(2rem, 4.5vw, 3.5rem); border-radius: 50%; border-color: #7896d9; }
.recharge-nav-end { justify-self: end; display: flex; align-items: flex-start; gap: clamp(.2rem, 1vw, .8rem); }
.recharge-nav .coin-counter { width: clamp(4.4rem, 12vw, 8.4rem); }
.recharge-hero { display: grid; align-items: end; grid-template-columns: .76fr 1.24fr; max-width: 61rem; margin: -.7rem auto 0; }
.recharge-team { width: 117%; max-width: none; margin: 0 -12% 0 0; align-self: center; z-index: 1; }
.recharge-heading img, .recharge-subtitle img, .recharge-pack > img:not(.recharge-featured) { width: 100%; }
.recharge-subtitle { width: min(85%, 36rem); margin: -.35rem auto 1.25rem; position: relative; z-index: 2; }
.recharge-packages { display: grid; gap: 1.25rem; width: min(100%, 69rem); margin: 0 auto; }
.recharge-pack { position: relative; width: min(100%, 24rem); margin-inline: auto; text-align: center; }
.recharge-featured { position: absolute; width: 68%; top: -.72rem; left: 16%; z-index: 1; pointer-events: none; }
.recharge-buy.artwork-control { width: 77%; margin: -9% auto 0; display: block; }
.recharge-note {
  display: flex; align-items: center; justify-content: center; gap: .4rem;
  width: fit-content; margin: .9rem auto .5rem; padding: .42rem .95rem;
  border: 2px solid #edb157; border-radius: 999px; background: #fff0cf;
  text-align: center; font-size: clamp(.8rem, 2.1vw, 1rem); font-weight: 900; line-height: 1.3;
}
.recharge-note .app-icon { flex: none; width: 1rem; height: 1rem; color: #6328b0; }
.recharge-help.artwork-control { width: min(100%, 27rem); margin: .5rem auto 0; }
.recharge-panel {
  position: relative; border: clamp(1.15rem, 4vw, 3.1rem) solid transparent;
  border-image: url('/images/official/recharge/frame.webp') 119 129 117 129 fill stretch; color: #0c154d;
}
.recharge-checkout-panel { width: min(100%, 58rem); margin: 1.4rem auto 0; padding: .25rem clamp(.25rem, 3vw, 1.5rem) .7rem; }
.recharge-checkout-mascot { display: none; position: absolute; width: clamp(6rem, 11vw, 11rem); height: auto; pointer-events: none; }
@media (min-width: 1120px) {
  .recharge-checkout-mascot { display: block; }
  .recharge-checkout-sophia { top: .15rem; left: -7.75rem; }
  .recharge-checkout-timi { top: 3.15rem; right: -7.25rem; }
}
.recharge-star { position: absolute; top: clamp(-3.65rem, -5vw, -1.85rem); left: 50%; transform: translateX(-50%); width: clamp(5.5rem, 17vw, 10rem); pointer-events: none; }
.recharge-plaque {
  margin: .75rem auto 0; width: fit-content; max-width: 100%; border: 2px solid #bd672f;
  border-radius: .8rem .8rem 1.1rem 1.1rem; padding: .35rem clamp(.5rem, 2vw, 1.6rem);
  background: repeating-linear-gradient(173deg, #a24e28 0 9px, #7d3518 10px 12px, #8c3f1b 15px 26px);
  color: #fff6e2; text-align: center; font-size: clamp(1.2rem, 4.8vw, 2.65rem); font-weight: 1000; line-height: 1.1;
  text-shadow: 1px 2px 1px #391004, 0 4px 2px #532412; text-transform: uppercase;
}
.recharge-plaque em { color: #ffe056; font-style: normal; display: block; }
.recharge-action {
  display: inline-flex; align-items: center; justify-content: center; gap: .4rem;
  min-height: 2.85rem; padding: .5rem .95rem; border: 2px solid; border-radius: 999px;
  font-size: clamp(.9rem, 2.2vw, 1.15rem); font-weight: 1000; text-align: center; text-transform: uppercase;
}
.recharge-action .app-icon { width: 1.15rem; height: 1.15rem; }
.recharge-action:disabled { opacity: .58; cursor: wait; }
.recharge-green { border-color: #63e224; background: linear-gradient(#49d400, #109807 49%, #067100); color: #fff; text-shadow: 0 2px 1px #174600; box-shadow: 0 4px 0 #134412; }
.recharge-green:not(:disabled):hover { filter: brightness(1.1); }
.recharge-back-action { border-color: #c33c2d; background: linear-gradient(#fff3e8, #ffd5b5); color: #861b13; box-shadow: 0 3px 0 #72150f; }
.recharge-success { width: min(100%, 56rem); display: grid; margin: 0 auto; }
.recharge-celebration { width: min(64%, 24rem); margin: 0 auto -.85rem; z-index: 1; }
.recharge-success-panel { padding: .3rem clamp(.15rem, 2vw, 1rem) .65rem; text-align: center; }
.recharge-success-panel .recharge-star, .recharge-confirm-panel .recharge-star { z-index: 2; }
.recharge-result {
  display: flex; align-items: center; justify-content: center; gap: .4rem; padding: .45rem .65rem; margin: 1rem auto .6rem; max-width: 35rem;
  border: 3px solid #ffc13b; border-radius: 1.25rem; background: radial-gradient(ellipse, #fffef0, #ffe9a9);
  font-size: clamp(.9rem, 2.8vw, 1.4rem); font-weight: 800; line-height: 1.3;
}
.recharge-result img { width: clamp(3.2rem, 13vw, 7rem); flex: none; }
.recharge-result strong { font-weight: 1000; }
.recharge-thanks { margin-bottom: .9rem; font-style: italic; font-weight: 800; }
.recharge-dialog.browser-dialog { width: min(47rem, calc(100% - 1rem)); padding: .45rem; }
.recharge-dialog-team { width: min(71%, 25rem); margin: 0 auto -1.55rem; position: relative; z-index: 1; }
.recharge-confirm-panel { text-align: center; padding: .5rem clamp(.05rem, 2vw, 1rem) .25rem; }
.recharge-confirm-panel h2 { font-size: clamp(1.15rem, 3.9vw, 2rem); font-weight: 1000; line-height: 1.05; text-transform: uppercase; }
.recharge-confirm-panel p { font-weight: 900; font-size: clamp(.85rem, 2.4vw, 1rem); margin-top: .3rem; }
.recharge-summary { width: min(100%, 30rem); margin: .35rem auto; display: block; }
.recharge-confirm-actions { display: grid; gap: .3rem; grid-template-columns: repeat(2, minmax(0, 1fr)); align-items: center; max-width: 34rem; margin-inline: auto; }
.recharge-confirm-note { background: #fff4db; border: 1px solid #eaa34e; width: fit-content; border-radius: 999px; padding: .3rem .7rem; margin-inline: auto; }
@media (min-width: 640px) {
  .recharge-packages { grid-template-columns: repeat(3, minmax(0, 1fr)); gap: .45rem; }
  .recharge-hero { margin-top: -1.5rem; }
}
@media (max-width: 639px) {
  .recharge-hero { width: min(100%, 30rem); }
  .recharge-dialog-team { margin-bottom: -.5rem; }
}
</style>
