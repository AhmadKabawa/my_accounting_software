begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $baseline$
begin
  if to_regprocedure('public.preview_manual_variant_price(bigint[],bigint,numeric,bigint)') is not null
     or md5(pg_get_functiondef('public.set_variants_price(bigint[],bigint,numeric,bigint,text,text)'::regprocedure)) is distinct from 'b43c5dab26072c6c80bbb24d44ef0238'
     or md5(pg_get_functiondef('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)'::regprocedure)) is distinct from '54cb01478e9d425fb9a850e758800263'
     or md5(pg_get_functiondef('erp.round_rule_price(numeric,bigint,bigint,numeric)'::regprocedure)) is distinct from 'bbfc9ead69e8051f87d93e9fb21f3685'
     or md5(pg_get_functiondef('erp.round_currency(numeric,bigint)'::regprocedure)) is distinct from '6b9f2101caf37c1928f5bf7a7a878d54'
     or md5(pg_get_functiondef('erp.fx_operational_conversion(bigint,bigint,timestamptz,bigint,text)'::regprocedure)) is distinct from '953cf09275933a1634e001038dc51149'
     or not exists (
       select 1 from pg_attribute where attrelid='public.variant_prices'::regclass and attname='amount'
         and not attisdropped and format_type(atttypid,atttypmod)='numeric(20,4)'
     ) then
    raise exception '129 manual price preview baseline changed';
  end if;
end $baseline$;

create function public.preview_manual_variant_price(
  p_variant_ids bigint[], p_price_list_id bigint, p_amount numeric, p_currency_id bigint default null
)
returns table(variant_id bigint, currency_id bigint, current_amount numeric, proposed_amount numeric,
              difference_amount numeric, as_of timestamptz)
language plpgsql stable security definer set search_path='' as $preview$
declare
  v_list_currency bigint;
  v_input_currency bigint;
  v_proposed numeric;
  v_at timestamptz:=now();
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Authenticated pricing actor required');
  end if;
  perform erp.require_perm(array['pricing.manage']);
  if p_amount is null or p_amount<=0 or p_amount::text in ('NaN','Infinity','-Infinity')
     or p_variant_ids is null or cardinality(p_variant_ids)=0 or array_position(p_variant_ids,null) is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid manual price preview input');
  end if;
  select p.currency_id into v_list_currency from public.price_lists p
    where p.id=p_price_list_id and p.is_active;
  if v_list_currency is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Price list unavailable');
  end if;
  v_input_currency:=coalesce(p_currency_id,v_list_currency);
  if not exists(select 1 from public.currencies c where c.id=v_input_currency and c.is_active)
     or exists(select 1 from unnest(p_variant_ids) x(id) left join public.product_variants v on v.id=x.id where v.id is null) then
    perform erp.raise_err('ERP22','INVALID_STATE','Currency or target variant unavailable');
  end if;

  v_proposed:=p_amount::numeric(20,4);
  if v_input_currency<>v_list_currency then
    v_proposed:=v_proposed*(erp.fx_operational_conversion(v_input_currency,v_list_currency,v_at,null,'PRICE')->>'rate')::numeric;
  end if;
  v_proposed:=erp.round_rule_price(v_proposed,v_list_currency,v_list_currency,null);

  return query
    select v.id,v_list_currency,c.amount,v_proposed,v_proposed-c.amount,v_at
    from public.product_variants v
    left join lateral erp.resolve_price_core(v.id,p_price_list_id,v_list_currency,v_at) c on true
    where v.id=any(p_variant_ids)
    order by v.id;
end $preview$;
revoke execute on function public.preview_manual_variant_price(bigint[],bigint,numeric,bigint)
  from public, anon, service_role;
grant execute on function public.preview_manual_variant_price(bigint[],bigint,numeric,bigint)
  to authenticated;
commit;
