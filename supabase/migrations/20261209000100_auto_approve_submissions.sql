begin;

create extension if not exists pg_cron;

create index if not exists submissions_pending_created_at_idx
  on public.submissions (created_at)
  where status = 'pending';

select cron.schedule(
  'pixlor-approve-pending-submissions',
  '5 seconds',
  $job$
    update public.submissions
    set status = 'approved'
    where status = 'pending'
      and created_at <= now() - interval '5 seconds';
  $job$
);

commit;
