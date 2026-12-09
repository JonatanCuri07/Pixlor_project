import type { SupabaseClient } from '@supabase/supabase-js'

export interface PixlorCoinBalance {
  user_id: string
  balance: number
  revision: number
}

export function usePixlorCoins() {
  const userId = useState<string | null>('pixlor-coins-user', () => null)
  const account = useState<PixlorCoinBalance | null>('pixlor-coins-account', () => null)

  function applyBalance(next: PixlorCoinBalance) {
    if (next.user_id !== userId.value || (account.value && next.revision < account.value.revision)) return
    account.value = next
  }

  function connect(supabase: SupabaseClient) {
    let channel: ReturnType<typeof supabase.channel> | undefined
    let subscribed = false
    let fetchingUser: string | null = null

    async function refreshBalance() {
      const id = userId.value
      if (!id || fetchingUser === id) return

      fetchingUser = id
      try {
        const { data, error } = await supabase.from('pixlor_coin_accounts')
          .select('user_id, balance, revision')
          .eq('user_id', id)
          .maybeSingle()
        if (!error) applyBalance(data ?? { user_id: id, balance: 0, revision: 0 })
      } catch {
        // The next refresh can recover from an interrupted request.
      } finally {
        if (fetchingUser === id) fetchingUser = null
      }
    }

    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
      const id = session?.user.id ?? null
      if (id === userId.value) return

      userId.value = id
      account.value = null
      subscribed = false
      if (channel) void supabase.removeChannel(channel)
      channel = undefined
      if (!id) return

      const walletChannel = supabase.channel(`pixlor-coins:${id}`)
      channel = walletChannel
      walletChannel.on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'pixlor_coin_accounts',
        filter: `user_id=eq.${id}`,
      }, ({ new: next }) => {
        if ('balance' in next) applyBalance(next as PixlorCoinBalance)
      }).subscribe((status) => {
        if (channel !== walletChannel) return
        subscribed = status === 'SUBSCRIBED'
        if (subscribed) void refreshBalance()
      })
      // Wait until the auth event has returned before making authenticated requests.
      setTimeout(() => { void refreshBalance() }, 0)
    })

    const refreshWhenVisible = () => {
      if (document.visibilityState === 'visible') void refreshBalance()
    }
    document.addEventListener('visibilitychange', refreshWhenVisible)
    const fallback = setInterval(() => {
      if (!subscribed || !account.value) refreshWhenVisible()
    }, 4000)

    return () => {
      subscription.unsubscribe()
      if (channel) void supabase.removeChannel(channel)
      channel = undefined
      clearInterval(fallback)
      document.removeEventListener('visibilitychange', refreshWhenVisible)
      account.value = null
      userId.value = null
    }
  }

  return { account: readonly(account), userId: readonly(userId), applyBalance, connect }
}
