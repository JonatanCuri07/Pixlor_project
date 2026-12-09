<script setup lang="ts">
useHead({ title: 'Tu aventura · Pixlor' })

const isSigningOut = ref(false)
const signOutError = ref('')

async function handleSignOut() {
  if (isSigningOut.value) return

  isSigningOut.value = true
  signOutError.value = ''

  try {
    const { error } = await useSupabase().auth.signOut({ scope: 'local' })
    if (error) {
      signOutError.value = 'No pudimos completar el cierre de sesión. Inténtalo nuevamente.'
      return
    }

    await navigateTo('/', { replace: true })
  } catch {
    signOutError.value = 'No pudimos completar el cierre de sesión. Inténtalo nuevamente.'
  } finally {
    isSigningOut.value = false
  }
}
</script>

<template>
  <div class="auth-screen menu-screen relative mx-auto">
    <BackButton to="/upload" label="Volver a subir creación" class="auth-back absolute left-0 top-0" />
    <PixlorLogo />
    <CharacterHero variant="menu" />
    <MagicPanel variant="menu" class="menu-panel flex flex-col gap-5">
      <h1 class="sr-only">Menú principal de Pixlor</h1>
      <ArtworkButton to="/profile" asset="menu/profile" label="MI PERFIL" />
      <ArtworkButton to="/store" asset="menu/store" label="TIENDA" />
      <ArtworkButton asset="menu/logout" label="CERRAR SESIÓN" class="mt-3" :disabled="isSigningOut" @click="handleSignOut" />
      <p v-if="isSigningOut" class="signup-prompt text-center font-bold" role="status">Cerrando sesión…</p>
      <p v-if="signOutError" class="signup-prompt text-center font-bold text-red-700" role="alert">{{ signOutError }}</p>
    </MagicPanel>
    <NuxtLink to="/upload" class="preview-link">Sube tu creación <AppIcon name="arrow" /></NuxtLink>
  </div>
</template>
