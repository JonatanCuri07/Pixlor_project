<script setup lang="ts">
const { connect } = usePixlorCoins()
let disconnect: (() => void) | undefined

onMounted(() => {
  disconnect = connect(useSupabase())
})
onBeforeUnmount(() => disconnect?.())
</script>

<template>
  <NuxtLayout>
    <NuxtPage />
  </NuxtLayout>
</template>
