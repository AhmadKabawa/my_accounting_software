-- FX-01: preserve immutable historical rates; only approval state may change.
-- Manual users may INSERT a manual quote, but cannot edit or delete any saved quote.
do $preflight$
begin
  if md5(pg_get_functiondef('erp.exchange_rate_guard()'::regprocedure))
     <> '232b39927165026c0973d8e7d6c43180' then
    raise exception 'FX-01 preflight failed: erp.exchange_rate_guard() changed after phase 0';
  end if;
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates'
      and policyname='p_update'
      and qual ilike '%fx.rate.manual%'
      and with_check ilike '%fx.rate.manual%'
  ) or not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates'
      and policyname='p_delete'
  ) then
    raise exception 'FX-01 preflight failed: exchange_rates policies differ from phase 0 baseline';
  end if;
end
$preflight$;

create or replace function erp.exchange_rate_guard()
returns trigger
language plpgsql
set search_path to ''
as $function$
begin
  if tg_op='DELETE' then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'أسعار الصرف لا تُحذف — أضف سعراً جديداً أو أوقف السعر');
  end if;

  if new.is_approved is distinct from old.is_approved
     and not erp.has_any_permission(array['fx.rate.manage']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'اعتماد أو إيقاف اعتماد سعر الصرف يتطلب صلاحية fx.rate.manage');
  end if;

  -- Approval is the only mutable field. Pair, rate, date, source and note
  -- remain an append-only historical record, whether approved or pending.
  if (to_jsonb(new)-array['is_approved','updated_at'])
     is distinct from
     (to_jsonb(old)-array['is_approved','updated_at']) then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'سجل سعر الصرف غير قابل للتعديل — أضف سعراً جديداً');
  end if;
  return new;
end
$function$;

drop policy if exists p_delete on public.exchange_rates;
drop policy if exists p_update on public.exchange_rates;
create policy p_update on public.exchange_rates
for update to authenticated
using ((select erp.has_any_permission('{fx.rate.manage}'::text[])))
with check ((select erp.has_any_permission('{fx.rate.manage}'::text[])));

notify pgrst,'reload schema';
