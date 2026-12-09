<script setup lang="ts">
defineProps<{ coins: number; price: string; busy: boolean; error: string }>()
const emit = defineEmits<{ pay: []; back: [] }>()

const values = reactive({ holder: '', number: '', expires: '', code: '' })
type CardField = keyof typeof values
const fields = [
  { key: 'holder', label: 'Nombre del titular', hint: 'Ingresa el nombre del titular', icon: 'user', mode: 'text', limit: 90 },
  { key: 'number', label: 'Número de tarjeta', hint: 'Ingresa el número de tarjeta', icon: 'cart', mode: 'numeric', limit: 19 },
  { key: 'expires', label: 'Vencimiento (MM/AA)', hint: 'MM/AA', icon: 'lock', mode: 'numeric', limit: 4 },
  { key: 'code', label: 'CVV', hint: 'CVV', icon: 'lock', mode: 'numeric', limit: 3 },
] as const
const validation = ref('')

function displayValue(key: CardField) {
  const value = values[key]
  if (key === 'number') return value.match(/.{1,4}/g)?.join(' ') ?? ''
  if (key === 'expires' && value.length > 2) return value.slice(0, 2) + '/' + value.slice(2)
  return value
}

function enterValue(key: CardField, limit: number, event: Event) {
  const input = event.target as HTMLInputElement
  const value = key === 'holder' ? input.value : input.value.replace(/\D/g, '')
  values[key] = value.slice(0, limit)
  input.value = displayValue(key)
  validation.value = ''
}

function clearCard() {
  Object.assign(values, { holder: '', number: '', expires: '', code: '' })
}

function showValidation(key: CardField, message: string) {
  validation.value = message
  document.getElementById('pixlor-card-' + key)?.focus()
}

function submitCard() {
  if (values.holder.trim().length < 2) {
    showValidation('holder', 'Ingresa el nombre del titular.')
    return
  }
  if (values.number.length < 13) {
    showValidation('number', 'Ingresa un número de tarjeta de 13 a 19 dígitos.')
    return
  }

  const date = new Date()
  const month = Number(values.expires.slice(0, 2))
  const year = 2000 + Number(values.expires.slice(2))
  if (values.expires.length !== 4 || month < 1 || month > 12 || year * 12 + month < date.getFullYear() * 12 + date.getMonth() + 1) {
    showValidation('expires', 'Ingresa una fecha de vencimiento vigente en formato MM/AA.')
    return
  }
  if (values.code.length !== 3) {
    showValidation('code', 'Ingresa un CVV de 3 dígitos.')
    return
  }
  validation.value = ''
  clearCard()
  emit('pay')
}

onBeforeUnmount(clearCard)
</script>

<template>
  <div class="recharge-checkout">
    <p class="checkout-intro">Ingresa los datos de tu tarjeta <small>Recarga sin cargo</small></p>
    <div class="checkout-package">
      <img src="/images/official/recharge/coin-stack.webp" alt="" />
      <span><strong>{{ coins }}</strong> Pixlor Coins</span>
      <span class="checkout-price">{{ price }}</span>
    </div>
    <form autocomplete="off" novalidate @submit.prevent="submitCard">
      <div class="checkout-columns">
        <fieldset class="demo-fields" :disabled="busy">
          <legend class="sr-only">Datos de la tarjeta</legend>
          <label v-for="field in fields" :key="field.key" :class="{ 'demo-field-wide': field.key === 'holder' || field.key === 'number' }" :for="'pixlor-card-' + field.key">
            <span>{{ field.label }}</span>
            <span class="demo-field-input">
              <AppIcon :name="field.icon" />
              <input
                :id="'pixlor-card-' + field.key"
                :value="displayValue(field.key)"
                :placeholder="field.hint"
                :inputmode="field.mode"
                :type="field.key === 'code' ? 'password' : 'text'"
                autocomplete="off"
                autocapitalize="off"
                :spellcheck="false"
                required
                @input="enterValue(field.key, field.limit, $event)"
              />
            </span>
          </label>
        </fieldset>
        <aside class="demo-card-area">
          <div class="demo-card-art" aria-hidden="true"><span></span><b>PIXLOR</b><small>•••• ••••</small></div>
          <span class="demo-card-label">Tarjeta de crédito o débito</span>
        </aside>
      </div>
      <p v-if="validation || error" class="checkout-error" role="alert">{{ validation || error }}</p>
      <div class="checkout-actions">
        <button class="recharge-action recharge-back-action" type="button" :disabled="busy" @click="emit('back')">← Volver</button>
        <button class="recharge-action recharge-green" type="submit" :disabled="busy">
          <AppIcon name="lock" /> {{ busy ? 'Procesando…' : 'Pagar ' + price }}
        </button>
      </div>
      <p v-if="busy" class="sr-only" role="status">Procesando el pago</p>
    </form>
  </div>
</template>

<style scoped>
.recharge-checkout { font-weight: 800; }
.checkout-intro { margin: .7rem auto 1rem; text-align: center; font-size: clamp(1rem, 2.3vw, 1.3rem); }
.checkout-intro small { display: block; margin-top: .2rem; font-size: .8rem; }
.checkout-package {
  display: flex;
  align-items: center;
  justify-content: center;
  flex-wrap: wrap;
  gap: 0 .7rem;
  max-width: 32rem;
  margin: 0 auto 1.2rem;
  padding: .25rem .65rem;
  border: 3px solid #ffc546;
  border-radius: 1.6rem;
  background: radial-gradient(ellipse, #fff7c7, #ffe099);
  color: #080d50;
}
.checkout-package img { width: clamp(2.9rem, 9vw, 5.5rem); }
.checkout-package strong { font-size: clamp(1.45rem, 4vw, 2.4rem); font-weight: 1000; line-height: 1; }
.checkout-price { padding: .1rem .55rem; border: 1px solid #6586d2; border-radius: 999px; background: linear-gradient(#f0f4ff, #b1c3f6); white-space: nowrap; }
.checkout-columns { display: grid; gap: 1rem; }
.demo-fields { display: grid; min-width: 0; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: .55rem .7rem; }
.demo-fields label { display: grid; gap: .2rem; font-size: .88rem; }
.demo-field-wide { grid-column: 1 / -1; }
.demo-field-input { display: flex; align-items: center; gap: .45rem; min-width: 0; padding-inline: .45rem; border: 1px solid #6b80bc; border-radius: .7rem; background: linear-gradient(#fff, #e6e9f7); }
.demo-field-input:focus-within { outline: 2px solid #6631d4; outline-offset: 2px; }
.demo-field-input .app-icon { width: 1rem; height: 1rem; flex: none; }
.demo-field-input input { min-width: 0; width: 100%; height: 2.6rem; background: transparent; color: #121953; outline: none; }
.demo-card-area { display: grid; align-content: center; justify-items: center; gap: .35rem; border: 1px solid #d0bdd7; border-radius: 1rem; padding: .7rem; background: #f4ecf5; }
.demo-card-art {
  width: min(100%, 8.5rem);
  aspect-ratio: 1.65;
  display: grid;
  grid-template-columns: 1fr auto;
  gap: .28rem;
  padding: .6rem;
  border: 1px solid #a699ff;
  border-radius: .65rem;
  background: linear-gradient(140deg, #ce5af9, #672ae3 46%, #1c3bb8 47%, #02a3fb);
  color: #fff;
  box-shadow: 0 4px 0 #20116a, 0 6px 8px #0e155649;
  font-size: .68rem;
  transform: rotate(-4deg);
}
.demo-card-art span { width: 1.3rem; aspect-ratio: 1.3; border-radius: .25rem; background: repeating-linear-gradient(90deg, transparent 0 4px, #b47419 4px 5px), linear-gradient(#ffe88c, #db9824); }
.demo-card-art small { grid-column: 1 / -1; text-align: left; font-size: .65rem; }
.demo-card-label { margin-top: .35rem; font-size: .77rem; text-align: center; }
.checkout-error { margin: .65rem 0; padding: .6rem; border: 1px solid #bc5750; border-radius: .7rem; background: #fff2ed; color: #861c16; }
.checkout-actions { margin-top: 1rem; display: flex; flex-wrap: wrap; justify-content: center; gap: .5rem; }
.checkout-actions > button { min-width: min(100%, 9rem); }
@media (min-width: 640px) {
  .checkout-columns { grid-template-columns: minmax(0, 2fr) minmax(8.5rem, 1fr); }
}
</style>
