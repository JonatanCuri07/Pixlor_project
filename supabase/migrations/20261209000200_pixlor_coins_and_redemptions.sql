begin;

create table public.pixlor_coin_accounts (
  user_id uuid primary key references auth.users (id),
  balance integer not null default 0 check (balance >= 0),
  revision bigint not null default 0
);

create table public.pixlor_coin_transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users (id),
  amount integer not null,
  submission_id bigint unique references public.submissions (id),
  product_id text,
  redemption_request_id uuid,
  created_at timestamptz not null default now(),
  unique (user_id, redemption_request_id),
  check (
    (amount > 0 and submission_id is not null and product_id is null and redemption_request_id is null)
    or (amount < 0 and submission_id is null and product_id is not null and redemption_request_id is not null)
  )
);

alter table public.pixlor_coin_accounts enable row level security;
alter table public.pixlor_coin_transactions enable row level security;
revoke all on public.pixlor_coin_accounts, public.pixlor_coin_transactions from public, anon, authenticated;
grant select on public.pixlor_coin_accounts to authenticated;
create policy "Read own Pixlor coin balance" on public.pixlor_coin_accounts for select to authenticated
using (user_id = (select auth.uid()));

alter publication supabase_realtime add table public.pixlor_coin_accounts;

create function public.credit_pixlor_submission() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.pixlor_coin_transactions (user_id, amount, submission_id)
  values (new.user_id, 35, new.id)
  on conflict (submission_id) do nothing;

  if found then
    insert into public.pixlor_coin_accounts as account (user_id, balance, revision)
    values (new.user_id, 35, 1)
    on conflict (user_id) do update
    set balance = account.balance + excluded.balance, revision = account.revision + 1;
  end if;

  return new;
end;
$$;

revoke all on function public.credit_pixlor_submission() from public, anon, authenticated;

create trigger credit_pixlor_approved_media
after update of status on public.submissions for each row
when (old.status is distinct from new.status and new.status = 'approved' and new.storage_path is not null)
execute function public.credit_pixlor_submission();

create function public.redeem_pixlor_reward(p_product_id text, p_request_id uuid)
returns public.pixlor_coin_accounts
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := auth.uid();
  v_balance public.pixlor_coin_accounts;
  v_previous_product text;
  v_cost integer;
begin
  if v_user_id is null then
    raise exception 'pixlor_sign_in_required';
  end if;
  if p_request_id is null then
    raise exception 'pixlor_request_required';
  end if;

  v_cost := case p_product_id
    when 'pen' then 35
    when 'notebook' then 70
    when 'keychain' then 80
    when 'stickers' then 65
    when 'cap' then 120
    when 'shirt' then 150
  end;
  if v_cost is null then
    raise exception 'pixlor_invalid_product';
  end if;

  select account.* into v_balance
  from public.pixlor_coin_accounts as account
  where account.user_id = v_user_id
  for update;

  if not found then
    raise exception 'pixlor_insufficient_coins';
  end if;

  select txn.product_id into v_previous_product
  from public.pixlor_coin_transactions as txn
  where txn.user_id = v_user_id and txn.redemption_request_id = p_request_id;

  if found then
    if v_previous_product <> p_product_id then
      raise exception 'pixlor_request_conflict';
    end if;
    return v_balance;
  end if;

  if v_balance.balance < v_cost then
    raise exception 'pixlor_insufficient_coins';
  end if;

  update public.pixlor_coin_accounts as account
  set balance = account.balance - v_cost, revision = account.revision + 1
  where account.user_id = v_user_id
  returning account.* into v_balance;

  insert into public.pixlor_coin_transactions (user_id, amount, product_id, redemption_request_id)
  values (v_user_id, -v_cost, p_product_id, p_request_id);

  return v_balance;
end;
$$;

revoke all on function public.redeem_pixlor_reward(text, uuid) from public, anon, authenticated;
grant execute on function public.redeem_pixlor_reward(text, uuid) to authenticated;

commit;
