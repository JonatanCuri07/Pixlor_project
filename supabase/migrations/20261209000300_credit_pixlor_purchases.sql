begin;

alter table public.pixlor_coin_transactions
  drop constraint pixlor_coin_transactions_check,
  add column purchase_reference text unique,
  add constraint pixlor_coin_transactions_movement_check check (
    (
      amount > 0
      and submission_id is not null
      and product_id is null
      and redemption_request_id is null
      and purchase_reference is null
    ) or (
      amount < 0
      and submission_id is null
      and product_id is not null
      and redemption_request_id is not null
      and purchase_reference is null
    ) or (
      amount in (60, 150, 300)
      and submission_id is null
      and product_id is null
      and redemption_request_id is null
      and purchase_reference is not null
    )
  );

create function public.credit_pixlor_purchase(
  p_user_id uuid,
  p_coins integer,
  p_purchase_reference text
)
returns public.pixlor_coin_accounts
language plpgsql security definer set search_path = '' as $$
declare
  v_reference text := nullif(btrim(p_purchase_reference), '');
  v_account public.pixlor_coin_accounts;
  v_previous public.pixlor_coin_transactions;
begin
  if p_user_id is null or p_coins is null or p_coins not in (60, 150, 300) or v_reference is null then
    raise exception 'pixlor_invalid_purchase';
  end if;

  insert into public.pixlor_coin_transactions (user_id, amount, purchase_reference)
  values (p_user_id, p_coins, v_reference)
  on conflict (purchase_reference) do nothing;

  if found then
    insert into public.pixlor_coin_accounts as account (user_id, balance, revision)
    values (p_user_id, p_coins, 1)
    on conflict (user_id) do update
    set balance = account.balance + excluded.balance, revision = account.revision + 1
    returning account.* into v_account;
  else
    select * into strict v_previous from public.pixlor_coin_transactions
    where purchase_reference = v_reference;
    if v_previous.user_id <> p_user_id or v_previous.amount <> p_coins then
      raise exception 'pixlor_purchase_conflict';
    end if;

    select * into strict v_account from public.pixlor_coin_accounts
    where user_id = p_user_id;
  end if;

  return v_account;
end;
$$;

revoke all on function public.credit_pixlor_purchase(uuid, integer, text) from public, anon, authenticated;
grant execute on function public.credit_pixlor_purchase(uuid, integer, text) to service_role;

create function public.complete_pixlor_project_recharge(p_coins integer, p_request_id uuid)
returns public.pixlor_coin_accounts
language plpgsql security definer set search_path = '' as $
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'pixlor_sign_in_required';
  end if;
  if p_request_id is null then
    raise exception 'pixlor_invalid_purchase';
  end if;

  return public.credit_pixlor_purchase(
    v_user_id, p_coins, 'project:' || v_user_id::text || ':' || p_request_id::text
  );
end;
$;

revoke all on function public.complete_pixlor_project_recharge(integer, uuid) from public, anon, authenticated;
grant execute on function public.complete_pixlor_project_recharge(integer, uuid) to authenticated;

commit;
