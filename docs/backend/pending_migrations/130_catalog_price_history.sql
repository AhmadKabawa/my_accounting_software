-- CAT-10: scoped price events backed by the deployed audit trigger.
begin;
set local lock_timeout = '4s';
set local search_path = pg_catalog, public;

do $baseline$
begin
  if to_regprocedure('public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)') is not null
     or exists (
       select 1 from supabase_migrations.schema_migrations
       where version ~ '^130($|_)' or name in ('130_catalog_price_history','catalog_price_history')
     ) then raise exception '130 price-history contract is already registered or present'; end if;

  if md5(pg_get_functiondef('erp.audit_row()'::regprocedure)) <> 'd1b15bb7015c048e7cffd4695cf7b7ad'
     or not exists (
       select 1 from pg_trigger t where t.tgrelid='public.variant_prices'::regclass and t.tgenabled='O'
         and pg_get_triggerdef(t.oid) =
           'CREATE TRIGGER trg_audit AFTER INSERT OR DELETE OR UPDATE ON public.variant_prices FOR EACH ROW EXECUTE FUNCTION erp.audit_row()'
     )
     or not exists (
       select 1 from pg_class c join pg_policy p on p.polrelid=c.oid
       where c.oid='public.audit_logs'::regclass and c.relrowsecurity
         and p.polname='p_read' and p.polcmd='r'
         and pg_get_expr(p.polqual,p.polrelid) = '( SELECT erp.has_permission(''audit.view''::text) AS has_permission)'
     )
     or not exists (
       select 1 from pg_class c join pg_policy p on p.polrelid=c.oid
       where c.oid='public.users'::regclass and c.relrowsecurity
         and p.polname='p_read' and p.polcmd='r'
         and pg_get_expr(p.polqual,p.polrelid) = '((id = ( SELECT auth.uid() AS uid)) OR ( SELECT erp.has_permission(''users.manage''::text) AS has_permission))'
     )
     or not has_column_privilege('authenticated','public.users','username','SELECT')
     or not has_table_privilege('authenticated','public.audit_logs','SELECT')
     or has_table_privilege('authenticated','public.audit_logs','INSERT') then
    raise exception '130 audit capture, read scope or actor ACL changed';
  end if;
end $baseline$;

create function public.list_variant_price_history(
  p_product_id bigint, p_variant_id bigint default null, p_price_list_id bigint default null,
  p_before_audit_id bigint default null, p_limit integer default 25
) returns table(
  audit_id bigint, occurred_at timestamptz, operation text, price_id text,
  variant_id bigint, price_list_id bigint, old_amount text, old_currency_id bigint,
  new_amount text, new_currency_id bigint, actor_username text
)
language plpgsql stable security invoker set search_path = ''
as $history$
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','يتطلب سجل السعر مستخدماً مصادقاً');
  end if;
  perform erp.require_perm(array['pricing.manage']);
  perform erp.require_perm(array['audit.view']);
  if p_product_id is null or p_product_id<=0 or p_variant_id<=0 or p_price_list_id<=0
     or p_before_audit_id<=0 or p_limit is null or p_limit<1 or p_limit>100 then
    perform erp.raise_err('ERP22','INVALID_STATE','نطاق سجل السعر أو صفحته غير صالح','PRICE_HISTORY_SCOPE_INVALID');
  end if;

  return query
  select a.id,a.created_at,a.action::text,a.entity_id,v.id,(s.snapshot->>'price_list_id')::bigint,
    case when a.action<>'CREATE' and jsonb_typeof(a.old_values->'amount')='number'
      then a.old_values->>'amount' end,
    case when a.action<>'CREATE' and jsonb_typeof(a.old_values->'currency_id')='number'
      then (a.old_values->>'currency_id')::bigint end,
    case when a.action<>'DELETE' and jsonb_typeof(a.new_values->'amount')='number'
      then a.new_values->>'amount' end,
    case when a.action<>'DELETE' and jsonb_typeof(a.new_values->'currency_id')='number'
      then (a.new_values->>'currency_id')::bigint end,
    u.username::text
  from public.audit_logs a
  cross join lateral (
    select case when a.action='DELETE' then a.old_values else a.new_values end as snapshot
  ) s
  join public.product_variants v on v.id::text=s.snapshot->>'variant_id'
  join public.products p on p.id=v.product_id
  left join public.users u on u.id=a.user_id
  where a.entity_type='variant_prices' and a.action in ('CREATE','UPDATE','DELETE')
    and p.id=p_product_id and (p_variant_id is null or v.id=p_variant_id)
    and jsonb_typeof(s.snapshot->'price_list_id')='number'
    and (p_price_list_id is null or s.snapshot->>'price_list_id'=p_price_list_id::text)
    and (p_before_audit_id is null or a.id<p_before_audit_id)
    and (a.action<>'UPDATE' or (
      a.old_values->>'variant_id'=a.new_values->>'variant_id'
      and a.old_values?'price_list_id'
      and (a.old_values->>'price_list_id') is not distinct from (a.new_values->>'price_list_id')
      and (a.old_values->'amount' is distinct from a.new_values->'amount'
           or a.old_values->'currency_id' is distinct from a.new_values->'currency_id')
    ))
  order by a.id desc limit p_limit;
end $history$;

revoke execute on function public.list_variant_price_history(bigint,bigint,bigint,bigint,integer)
  from public, anon, service_role;
grant execute on function public.list_variant_price_history(bigint,bigint,bigint,bigint,integer) to authenticated;

notify pgrst, 'reload schema';
commit;
