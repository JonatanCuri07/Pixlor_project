<script setup lang="ts">
import type { Product } from '~/data/products'
defineProps<{ product: Product | null; stage: 'confirm' | 'success' | null; busy: boolean; error: string }>()
const emit = defineEmits<{ confirm: []; close: [] }>()

const { whatsappNumber } = useRuntimeConfig().public
const whatsappDigits = typeof whatsappNumber === 'string'
  ? whatsappNumber.trim().replace(/[\s()-]/g, '').replace(/^\+/, '')
  : ''
const whatsappUrl = /^[1-9]\d{1,14}$/.test(whatsappDigits) ? `https://wa.me/${whatsappDigits}` : undefined
</script>

<template>
  <MagicModal :open="stage !== null" :busy="busy" :title-id="stage === 'success' ? 'success-title' : 'confirm-title'" :variant="stage === 'success' ? 'success' : 'confirm'" @close="emit('close')">
    <template #artwork>
      <div v-if="stage === 'confirm'" class="confirmation-actions absolute grid grid-cols-2 gap-2">
        <ArtworkButton asset="confirm/accept" desktop-asset="confirm/accept" label="SÍ, CANJEAR" :disabled="busy" @click="emit('confirm')" />
        <ArtworkButton asset="confirm/cancel" desktop-asset="confirm/cancel" label="CANCELAR" :disabled="busy" @click="emit('close')" />
      </div>
      <template v-else-if="stage === 'success'">
        <img src="/images/official/desktop/success/bunny.webp" alt="" aria-hidden="true" class="success-bunny hidden lg:block" />
        <div class="success-copy sr-only">
          <h2 id="success-title">¡LISTO!</h2>
          <p class="success-copy-heading">Tu premio ha sido canjeado.</p>
          <p v-if="whatsappUrl">Comunícate con nuestro asistente de Pixlor por WhatsApp para conocer los métodos de recojo y dónde puedes recoger tu premio.</p>
          <p v-else>El contacto por WhatsApp aún no está disponible.</p>
        </div>
        <ArtworkButton asset="success/whatsapp" desktop-asset="success/whatsapp" :label="whatsappUrl ? 'Hablar por WhatsApp' : 'WhatsApp no disponible'" :to="whatsappUrl" :disabled="!whatsappUrl" :target="whatsappUrl ? '_blank' : undefined" class="success-whatsapp absolute" />
      </template>
    </template>
    <h2 v-if="stage !== 'success'" id="confirm-title" class="sr-only">¿ESTÁS SEGURO QUE QUIERES CANJEAR ESTE ARTÍCULO?</h2>
    <p v-if="product" class="modal-product mx-auto mt-2 w-fit max-w-full rounded-2xl bg-orange-50 px-4 py-2 text-center text-sm font-black">{{ product.name }} · {{ product.price }} Coins</p>
    <p v-if="busy" class="local-notice mx-auto mt-2 w-fit text-center" role="status">Canjeando el artículo…</p>
    <p v-if="error" class="local-notice notice-error mx-auto mt-2 w-fit text-center" role="alert">{{ error }}</p>
    <div v-if="stage === 'success'" class="success-actions mx-auto mt-2">
      <ArtworkButton asset="success/return" desktop-asset="success/return" label="Volver a la tienda" @click="emit('close')" />
    </div>
  </MagicModal>
</template>
