-- Restore the phase-0 policy and guard state (migration 48).
do $preflight$
begin
  if md5(pg_get_functiondef('erp.exchange_rate_guard()'::regprocedure))
     <> 'ba1837c907611752c4ddc8bfd9b80ab6' then
    raise exception 'FX-01 rollback preflight failed: immutable guard changed';
  end if;
  if not exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates'
      and policyname='p_update' and qual ilike '%fx.rate.manage%'
      and with_check ilike '%fx.rate.manage%'
  ) or exists (
    select 1 from pg_policies
    where schemaname='public' and tablename='exchange_rates' and policyname='p_delete'
  ) then
    raise exception 'FX-01 rollback preflight failed: immutable policies changed';
  end if;
end
$preflight$;

create or replace function erp.exchange_rate_guard()
returns trigger
language plpgsql
set search_path to ''
as $function$
declare
  v_rate_fields_changed boolean;
begin
  if tg_op='DELETE' then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'أسعار الصرف لا تُحذف — أضف سعراً جديداً أو أوقف السعر (is_approved = false)');
  end if;
  if new.source is distinct from old.source then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'مصدر سعر الصرف لا يتغير بعد إنشائه');
  end if;
  if new.is_approved is distinct from old.is_approved
     and not erp.has_any_permission(array['fx.rate.manage']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'اعتماد أو إيقاف اعتماد سعر الصرف يتطلب صلاحية fx.rate.manage');
  end if;
  v_rate_fields_changed :=
    new.from_currency_id is distinct from old.from_currency_id
    or new.to_currency_id is distinct from old.to_currency_id
    or new.rate is distinct from old.rate
    or new.rate_date is distinct from old.rate_date;
  if old.is_approved and v_rate_fields_changed then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'السعر المعتمد لا يُعدَّل؛ أضف سعراً جديداً');
  end if;
  if not old.is_approved and v_rate_fields_changed
     and not erp.has_any_permission(array['fx.rate.manual','fx.rate.manage']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED',
      'تعديل سعر غير معتمد يتطلب صلاحية fx.rate.manual');
  end if;
  if (to_jsonb(new)-array['is_approved','note','updated_at',
      'from_currency_id','to_currency_id','rate','rate_date'])
     is distinct from
     (to_jsonb(old)-array['is_approved','note','updated_at',
      'from_currency_id','to_currency_id','rate','rate_date']) then
    perform erp.raise_err('ERP06','FX_RATE_IMMUTABLE',
      'لا يمكن تعديل حقول سعر الصرف الأخرى');
  end if;
  return new;
end
$function$;

create policy p_delete on public.exchange_rates
for delete to authenticated
using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));
drop policy if exists p_update on public.exchange_rates;
create policy p_update on public.exchange_rates
for update to authenticated
using ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])))
with check ((select erp.has_any_permission('{fx.rate.manage,fx.rate.manual}'::text[])));

notify pgrst,'reload schema';
