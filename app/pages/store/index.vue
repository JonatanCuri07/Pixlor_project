<script setup lang="ts">
import type { PixlorCoinBalance } from '~/composables/usePixlorCoins'
import type { Product } from '~/data/products'

useHead({ title: 'Tienda de recompensas · Pixlor' })
const { applyBalance } = usePixlorCoins()
const selectedProduct = shallowRef<Product | null>(null)
const stage = ref<'confirm' | 'success' | null>(null)
const isRedeeming = ref(false)
const redeemError = ref('')
let requestId: string | undefined

const selectProduct = (product: Product) => {
  selectedProduct.value = product
  requestId = undefined
  redeemError.value = ''
  stage.value = 'confirm'
}

const closeRedeem = () => {
  if (isRedeeming.value) return
  stage.value = null
  selectedProduct.value = null
}

async function redeemProduct() {
  const product = selectedProduct.value
  if (!product || stage.value !== 'confirm' || isRedeeming.value) return

  isRedeeming.value = true
  redeemError.value = ''
  try {
    const supabase = useSupabase()
    const { data, error } = await supabase.rpc('redeem_pixlor_reward', {
      p_product_id: product.id,
      p_request_id: requestId ??= crypto.randomUUID(),
    }).single<PixlorCoinBalance>()

    if (error) {
      redeemError.value = error.message === 'pixlor_insufficient_coins'
        ? 'No tienes suficientes Pixlor Coins para canjear este artículo.'
        : error.message === 'pixlor_sign_in_required' || error.code === '42501'
          ? 'Inicia sesión para canjear este artículo.'
          : 'No pudimos completar el canje. Inténtalo de nuevo.'
      return
    }

    applyBalance(data)
    stage.value = 'success'
  } catch {
    redeemError.value = 'No pudimos completar el canje. Inténtalo de nuevo.'
  } finally {
    isRedeeming.value = false
  }
}
</script>

<template>
  <StoreView @select="selectProduct" />
  <RedeemModal :product="selectedProduct" :stage="stage" :busy="isRedeeming" :error="redeemError" @confirm="redeemProduct" @close="closeRedeem" />
</template>
