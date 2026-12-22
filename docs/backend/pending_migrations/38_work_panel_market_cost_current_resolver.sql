-- B6 adaptation for PR01–PR11; pending, DO NOT apply legacy migration 14.
-- Run original migration 13 data model only after B2 and validate its exact deployment.
-- This patch deliberately leaves all accounting readers and the rule winner unchanged.
begin;
create or replace function erp.resolve_pricing_cost(p_variant bigint,p_at timestamptz,p_basis text)
returns numeric language plpgsql stable security definer set search_path to '' as $$
declare
  v_at timestamptz:=coalesce(p_at,now()); v_purchase numeric; v_purchase_at timestamptz;
  v_market numeric; v_market_at timestamptz;
begin
  if p_basis='average' then return erp.resolve_cost_basis(p_variant,v_at,'average'); end if;
  if p_basis is distinct from 'last_purchase' then
    perform erp.raise_err('ERP22','INVALID_STATE','Unsupported price cost basis');
  end if;
  select vc.last_purchase_cost,vc.last_purchase_cost_at into v_purchase,v_purchase_at
    from public.variant_costs vc where vc.variant_id=p_variant;
  select mc.cost_base,mc.created_at into v_market,v_market_at
    from public.variant_market_costs mc where mc.variant_id=p_variant and mc.created_at<=v_at
    order by mc.created_at desc,mc.id desc limit 1;
  if v_market is not null and (v_purchase is null or v_purchase_at is null or v_market_at>=v_purchase_at) then
    return v_market;
  end if;
  return erp.resolve_cost_basis(p_variant,v_at,'last_purchase');
end $$;
revoke all on function erp.resolve_pricing_cost(bigint,timestamptz,text) from public,anon,authenticated;
do $patch$
declare v_core text; v_tab text;
begin
  v_core:=pg_get_functiondef('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)'::regprocedure);
  v_tab:=pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure);
  if strpos(v_core,'erp.pick_price_rule(')=0 or strpos(v_tab,'erp.pick_price_rule(')=0
     or strpos(v_core,'erp.resolve_cost_basis(p_variant, p_at, v_w.cost_basis)')=0
     or strpos(v_tab,'erp.resolve_cost_basis(r.id, v_now, v_rule.cost_basis)')=0 then
    raise exception 'Current pricing resolver changed; inspect, do not overwrite';
  end if;
  execute replace(v_core,'erp.resolve_cost_basis(p_variant, p_at, v_w.cost_basis)',
                         'erp.resolve_pricing_cost(p_variant, p_at, v_w.cost_basis)');
  execute replace(v_tab,'erp.resolve_cost_basis(r.id, v_now, v_rule.cost_basis)',
                        'erp.resolve_pricing_cost(r.id, v_now, v_rule.cost_basis)');
end $patch$;
create or replace function erp.market_cost_pricing_ready()
returns boolean language sql stable security definer set search_path to '' as $$
select to_regclass('public.variant_market_costs') is not null
  and pg_get_functiondef('erp.resolve_price_core(bigint,bigint,bigint,timestamptz)'::regprocedure) like '%erp.resolve_pricing_cost%'
  and pg_get_functiondef('public.get_product_rule_pricing(bigint,bigint)'::regprocedure) like '%erp.resolve_pricing_cost%';
$$;
revoke all on function erp.market_cost_pricing_ready() from public,anon,authenticated;
notify pgrst,'reload schema';
commit;
