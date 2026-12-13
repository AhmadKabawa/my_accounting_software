-- PRICE-3 migration 14 rollback-only contract checks. Isolated DB only.
begin;
do $test$
declare v_resolver text; v_price text; v_rule text; v_applicable text; v_guard text; v_winner text;
  v_uid uuid; v_product bigint; v_variant bigint; v_list bigint; v_currency bigint;
  v_rule_price numeric; v_resolved numeric; v_market numeric; v_average numeric;
  v_manual_variant bigint; v_manual_list bigint; v_manual_amount numeric; v_manual_resolved numeric;
  v_base bigint; v_multi_scope_rule bigint; v_wrong_brand bigint;
begin
 select ur.user_id into v_uid
   from public.user_roles ur join public.roles r on r.id = ur.role_id
  where r.code = 'SUPER_ADMIN' order by ur.id limit 1;
 if v_uid is null then raise exception 'PRICE-FIX-1 tests require a SUPER_ADMIN fixture'; end if;
 perform set_config('request.jwt.claim.sub',v_uid::text,true);
 perform set_config('request.jwt.claims',json_build_object('sub',v_uid,'role','authenticated')::text,true);
 if to_regprocedure('erp.resolve_pricing_cost(bigint,timestamp with time zone,text)') is null then raise exception 'erp.resolve_pricing_cost missing'; end if;
 if not erp.market_cost_pricing_ready() then raise exception 'Market cost deployment gate did not detect the complete resolver wiring'; end if;
 v_winner:=pg_get_functiondef('erp.resolve_product_pricing_rule(bigint,bigint)'::regprocedure);
 if v_winner is null
    or v_winner not ilike '%pr.product_id is null or pr.product_id = p.id%'
    or v_winner not ilike '%pr.category_id is null or exists%'
    or v_winner not ilike '%pr.brand_id is null or pr.brand_id = p.brand_id%'
    or v_winner not ilike '%pr.product_type_id is null or pr.product_type_id = p.product_type_id%' then
   raise exception 'Shared winner resolver must require every populated scope to match';
 end if;
 v_resolver:=pg_get_functiondef('erp.resolve_pricing_cost(bigint,timestamp with time zone,text)'::regprocedure);
 if v_resolver not ilike '%resolve_cost_basis%average%' or v_resolver not ilike '%variant_market_costs%' or v_resolver not ilike '%last_purchase_cost_at%' or v_resolver not ilike '%created_at <= v_at%' then raise exception 'Resolver must preserve average and select newest eligible market/purchase cost at p_at'; end if;
 v_price:=pg_get_functiondef('public.resolve_price(bigint,bigint,bigint,timestamp with time zone)'::regprocedure);
 if v_price not ilike '%erp.resolve_pricing_cost%' or v_price not ilike '%erp.resolve_product_pricing_rule%' or v_price not ilike '%erp.round_currency%' then raise exception 'resolve_price must use shared cost and rule resolvers plus erp.round_currency'; end if;
 v_rule:=pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure);
 if v_rule not ilike '%erp.resolve_pricing_cost%' or v_rule not ilike '%erp.resolve_product_pricing_rule%' or v_rule not ilike '%erp.round_currency%' then raise exception 'get_product_rule_pricing must use shared winner, market-cost resolver and currency rounding'; end if;
 v_applicable:=pg_get_functiondef('public.get_product_applicable_rules(bigint,bigint)'::regprocedure);
 if v_applicable ilike '%resolve_cost_basis%' or v_applicable ilike '%resolve_pricing_cost%' or v_applicable not ilike '%erp.resolve_product_pricing_rule%' or v_applicable not ilike '%product_scope desc%' or v_applicable not ilike '%category_scope desc%' or v_applicable not ilike '%brand_scope desc%' or v_applicable not ilike '%product_type_scope desc%' then raise exception 'get_product_applicable_rules must remain metadata-only and rank the shared winner consistently'; end if;
 select pg_get_functiondef(tgfoid) into v_guard from pg_trigger where tgname='sale_item_guard' and not tgisinternal limit 1;
 if v_guard is null or v_guard not ilike '%resolve_price%' then raise exception 'sale_item_guard must continue using resolve_price'; end if;
 if exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('refresh_draft_line_prices','get_draft_price_warnings') and pg_get_functiondef(p.oid) not ilike '%resolve_price%') then raise exception 'Draft price functions must use resolve_price'; end if;

 -- Market-only last-purchase basis must use the market observation, while
 -- average basis must continue to resolve from accounting cost data.
 select vc.variant_id, vc.average_cost into v_variant, v_average
   from public.variant_costs vc
  where vc.average_cost is not null and vc.average_cost > 0
  order by vc.variant_id limit 1;
 if v_variant is null then raise exception 'Market/average behavior test requires an average-cost fixture'; end if;
 update public.variant_costs set last_purchase_cost = null, last_purchase_cost_at = null
  where variant_id = v_variant;
 v_base := erp.base_currency_id();
 v_market := v_average * 2;
 insert into public.variant_market_costs
   (variant_id,input_amount,input_currency_id,cost_base,exchange_rate,reason,created_by,created_at)
 values (v_variant,v_market,v_base,v_market,1,'PRICE-FIX-1 market-only rollback test',v_uid,clock_timestamp());
 if erp.resolve_pricing_cost(v_variant,clock_timestamp(),'last_purchase') is distinct from v_market then
   raise exception 'Market-only last_purchase basis did not select the market observation';
 end if;
 if erp.resolve_pricing_cost(v_variant,clock_timestamp(),'average') is distinct from v_average then
   raise exception 'Average basis must remain independent from market observations';
 end if;

 -- Manual price remains first in resolve_price even after a newer market-cost row.
 select vp.variant_id, vp.price_list_id, vp.amount
   into v_manual_variant, v_manual_list, v_manual_amount
   from public.variant_prices vp
   join public.price_lists pl on pl.id=vp.price_list_id and pl.is_active
  where (vp.valid_from is null or vp.valid_from<=now())
    and (vp.valid_to is null or vp.valid_to>now())
  order by vp.variant_id, vp.id limit 1;
 if v_manual_variant is null then raise exception 'Manual-price behavior test requires an active variant_prices fixture'; end if;
 insert into public.variant_market_costs
   (variant_id,input_amount,input_currency_id,cost_base,exchange_rate,reason,created_by,created_at)
 values (v_manual_variant,999,v_base,999,1,'PRICE-FIX-1 manual override rollback test',v_uid,clock_timestamp());
 select rp.amount into v_manual_resolved
   from public.resolve_price(v_manual_variant,v_manual_list,null,now()) rp;
 if v_manual_resolved is distinct from v_manual_amount then
   raise exception 'Market cost must not override a manual variant price (expected %, got %)',v_manual_amount,v_manual_resolved;
 end if;

 -- Rule preview and sale resolution must produce the same rounded price.
 select p.id, pl.id, v.id, pl.currency_id
   into v_product, v_list, v_variant, v_currency
   from public.price_rules pr
   join public.products p
     on (pr.product_id is null or pr.product_id=p.id)
    and (pr.brand_id is null or pr.brand_id=p.brand_id)
    and (pr.product_type_id is null or pr.product_type_id=p.product_type_id)
    and (pr.category_id is null or exists (
      select 1 from public.product_categories pc where pc.product_id=p.id and pc.category_id=pr.category_id))
   join public.price_lists pl on pl.is_active and (pr.price_list_id is null or pr.price_list_id=pl.id)
   join public.product_variants v on v.product_id=p.id
  where pr.is_active and pr.calculation_method in ('markup','margin')
    and not exists (
      select 1 from public.variant_prices vp
       where vp.variant_id=v.id and vp.price_list_id=pl.id
         and (vp.valid_from is null or vp.valid_from<=now())
         and (vp.valid_to is null or vp.valid_to>now()))
  order by p.id,v.id,pl.id limit 1;
 if v_variant is null then raise exception 'Rule parity test requires an active rule/list/variant without a manual price'; end if;

 -- A product-scoped rule with a mismatching brand scope must not apply just
 -- because the product_id matches. The deliberately highest-priority test
 -- rule would win under the old OR-style matching behavior.
 select b.id into v_wrong_brand
   from public.brands b
  where b.id <> (select p.brand_id from public.products p where p.id = v_product)
  order by b.id limit 1;
 if v_wrong_brand is null then raise exception 'Multi-scope behavior test requires a second brand fixture'; end if;
 insert into public.price_rules
   (name,code,calculation_method,percentage,brand_id,product_id,price_list_id,priority,is_active,cost_basis)
 values
   ('PRICE-FIX-1 multi-scope rollback test',
    'PRICE_FIX1_MULTI_SCOPE_' || txid_current()::text,
    'markup',1,v_wrong_brand,v_product,v_list,-99999,true,'last_purchase')
 returning id into v_multi_scope_rule;
 if erp.resolve_product_pricing_rule(v_product,v_list) = v_multi_scope_rule then
   raise exception 'A rule with a mismatching brand scope must not match by product_id alone';
 end if;
 if exists (
   select 1 from public.get_product_applicable_rules(v_product,v_list) ar
    where ar.rule_id = v_multi_scope_rule
 ) then
   raise exception 'get_product_applicable_rules must exclude a multi-scope rule when any populated scope fails';
 end if;
 update public.currencies set rounding_method='UP',rounding_increment=1 where id=v_currency;
 if erp.round_currency(1.01,v_currency) <> 2 then
   raise exception 'UP rounding must round 1.01 to 2 with increment 1';
 end if;
 select rp.rule_price into v_rule_price
   from public.get_product_rule_pricing(v_product,v_list) rp
  where rp.variant_id=v_variant;
 select rp.amount into v_resolved
   from public.resolve_price(v_variant,v_list,null,now()) rp;
 if v_rule_price is null or v_resolved is null or v_rule_price is distinct from v_resolved then
   raise exception 'Rule preview must equal resolve_price after UP rounding (preview %, sale %)',v_rule_price,v_resolved;
 end if;

end $test$;
rollback;
