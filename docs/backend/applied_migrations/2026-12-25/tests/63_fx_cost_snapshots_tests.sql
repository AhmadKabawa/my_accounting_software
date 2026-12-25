begin;
do $test$
declare
  v_user uuid; v_variant bigint; v_currency bigint; v_quote numeric;
  v_expected numeric; v_result numeric; v_row public.cost_adjustments;
begin
  select u.id into v_user from public.users u
  join public.user_roles ur on ur.user_id=u.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  where p.code='costs.manage' order by u.id limit 1;
  if v_user is null then raise exception 'No cost manager fixture'; end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);
  select v.id into v_variant from public.product_variants v
    where not exists(select 1 from public.inventory_balances i where i.variant_id=v.id and i.quantity_on_hand>0)
    order by v.id limit 1;
  select c.id into v_currency from public.currencies c where c.is_active
    and c.id<>erp.base_currency_id() and exists(select 1 from public.exchange_rates r
      where r.from_currency_id=erp.base_currency_id() and r.to_currency_id=c.id
        and r.is_approved and r.rate_date<=now()) order by c.id limit 1;
  if v_variant is null or v_currency is null then raise exception 'No cost/FX fixture'; end if;
  v_quote := (erp.fx_quote(v_currency,erp.fx_side('COST_PURCHASE'),now(),null)->>'quote')::numeric;
  v_expected := round(10000000::numeric/(erp.fx_quote(v_currency,'BOOK',now(),null)->>'quote')::numeric,4);
  v_result := public.set_variant_cost(v_variant,10000000,v_currency,'FX-63 rollback test',v_quote,erp.fx_side('COST_PURCHASE'),null);
  if v_result<>v_expected then raise exception 'Cost book valuation mismatch'; end if;
  select * into v_row from public.cost_adjustments where target_id=v_variant and reason='FX-63 rollback test' order by id desc limit 1;
  if v_row.fx_quote is distinct from v_quote or v_row.fx_rate_id is null
    or v_row.fx_book_quote is null or v_row.new_cost_base<>v_expected then
    raise exception 'Cost FX snapshot missing or wrong';
  end if;
  begin
    perform public.set_variant_cost(v_variant,10,v_currency,'FX-63 forged test',v_quote*2,erp.fx_side('COST_PURCHASE'),null);
    raise exception 'FX-63 accepted forged quote';
  exception when sqlstate 'ERP15' then null;
  end;
end
$test$;
rollback;
