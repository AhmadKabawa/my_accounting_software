-- PRICE-3 migration 14 rollback-only contract checks. Isolated DB only.
begin;
do $test$
declare v_resolver text; v_price text; v_rule text; v_applicable text; v_guard text;
begin
 if to_regprocedure('erp.resolve_pricing_cost(bigint,timestamp with time zone,text)') is null then raise exception 'erp.resolve_pricing_cost missing'; end if;
 if not erp.market_cost_pricing_ready() then raise exception 'Market cost deployment gate did not detect the complete resolver wiring'; end if;
 v_resolver:=pg_get_functiondef('erp.resolve_pricing_cost(bigint,timestamp with time zone,text)'::regprocedure);
 if v_resolver not ilike '%resolve_cost_basis%average%' or v_resolver not ilike '%variant_market_costs%' or v_resolver not ilike '%last_purchase_cost_at%' or v_resolver not ilike '%created_at <= v_at%' then raise exception 'Resolver must preserve average and select newest eligible market/purchase cost at p_at'; end if;
 v_price:=pg_get_functiondef('public.resolve_price(bigint,bigint,bigint,timestamp with time zone)'::regprocedure);
 if v_price not ilike '%erp.resolve_pricing_cost%' then raise exception 'resolve_price must use erp.resolve_pricing_cost'; end if;
 v_rule:=pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure);
 if v_rule not ilike '%erp.resolve_pricing_cost%' then raise exception 'get_product_rule_pricing must use new resolver'; end if;
 v_applicable:=pg_get_functiondef('public.get_product_applicable_rules(bigint,bigint)'::regprocedure);
 if v_applicable ilike '%resolve_cost_basis%' or v_applicable ilike '%resolve_pricing_cost%' then raise exception 'get_product_applicable_rules remains metadata-only'; end if;
 select pg_get_functiondef(tgfoid) into v_guard from pg_trigger where tgname='sale_item_guard' and not tgisinternal limit 1;
 if v_guard is null or v_guard not ilike '%resolve_price%' then raise exception 'sale_item_guard must continue using resolve_price'; end if;
 if exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('refresh_draft_line_prices','get_draft_price_warnings') and pg_get_functiondef(p.oid) not ilike '%resolve_price%') then raise exception 'Draft price functions must use resolve_price'; end if;
end $test$;
rollback;
