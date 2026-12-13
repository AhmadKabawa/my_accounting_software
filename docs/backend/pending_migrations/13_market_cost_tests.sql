-- PRICE-3 migration 13 structural/rollback checks. Run only on isolated test DB.
begin;
do $test$
declare v_policies integer; v_body text; v_variant_id bigint; v_after timestamptz; v_market_at timestamptz; v_cost numeric; v_uid uuid; v_base bigint;
begin
 if to_regclass('public.variant_market_costs') is null then raise exception 'variant_market_costs is missing'; end if;
 if to_regprocedure('erp.market_cost_pricing_ready()') is null then raise exception 'Market cost deployment gate is missing'; end if;
 if not exists(select 1 from information_schema.columns where table_schema='public' and table_name='variant_costs' and column_name='last_purchase_cost_at' and data_type='timestamp with time zone') then raise exception 'last_purchase_cost_at is missing'; end if;
 select count(*) into v_policies from pg_policies where schemaname='public' and tablename='variant_market_costs' and cmd in ('INSERT','UPDATE','DELETE','ALL');
 if v_policies<>0 then raise exception 'Market cost history must not expose direct write policies'; end if;
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='variant_market_costs' and cmd='SELECT' and qual ilike '%costs.view%' and qual ilike '%costs.manage%') then raise exception 'Expected costs.view/costs.manage read policy'; end if;
 select pg_get_functiondef('public.set_variants_market_cost(bigint[],numeric,bigint,text)'::regprocedure) into v_body;
 if v_body not ilike '%market_cost_pricing_ready%' then raise exception 'Writer must fail closed until resolver integration is ready'; end if;
 if v_body not ilike '%erp.require_perm%' or v_body not ilike '%costs.manage%' or v_body not ilike '%erp.resolve_rate%' or v_body not ilike '%auth.uid()%' then raise exception 'Writer is missing permission, FX or actor capture'; end if;
 if v_body ilike '%public.variant_costs%' or v_body ilike '%public.cost_adjustments%' or v_body ilike '%journal_entries%' then raise exception 'Market cost writer must not mutate accounting valuation or ledger'; end if;
 if to_regprocedure('public.get_product_market_costs(bigint)') is null or to_regprocedure('public.get_variant_market_cost_history(bigint)') is null then raise exception 'Market cost read RPCs are missing'; end if;
 if pg_get_functiondef('public.get_product_market_costs(bigint)'::regprocedure) not ilike '%market_cost_pricing_ready%' then raise exception 'Current-cost RPC must fail closed until pricing integration is ready'; end if;
 if pg_get_functiondef('public.get_variant_market_cost_history(bigint)'::regprocedure) not ilike '%market_cost_pricing_ready%' then raise exception 'History RPC must fail closed until pricing integration is ready'; end if;
 if not exists(select 1 from pg_trigger where tgrelid='public.variant_costs'::regclass and tgname='trg_variant_costs_last_purchase_cost_at' and not tgisinternal) then raise exception 'Last purchase timestamp trigger is missing'; end if;
 if not exists(
   select 1 from pg_trigger t join pg_proc p on p.oid=t.tgfoid
    where t.tgrelid='public.variant_market_costs'::regclass and p.proname='forbid_change' and not t.tgisinternal
 ) then raise exception 'Core make_append_only trigger is missing'; end if;
 if position('erp.resolve_rate' in v_body)=0 or position('insert into public.variant_market_costs' in v_body)<position('erp.resolve_rate' in v_body) then raise exception 'FX must be resolved before the first insert'; end if;
 -- Exercise purchase -> market -> purchase at the same amount. clock_timestamp()
 -- makes separate events distinguishable even inside this rollback transaction.
 select ur.user_id into v_uid
   from public.user_roles ur join public.roles r on r.id = ur.role_id
  where r.code = 'SUPER_ADMIN' order by ur.id limit 1;
 if v_uid is null then raise exception 'Timestamp behavior test requires a SUPER_ADMIN fixture'; end if;
 perform set_config('request.jwt.claim.sub', v_uid::text, true);
 perform set_config('request.jwt.claims',
   json_build_object('sub', v_uid, 'role', 'authenticated')::text, true);
 select vc.variant_id, vc.last_purchase_cost
   into v_variant_id, v_cost
   from public.variant_costs vc
  where vc.last_purchase_cost is not null
  order by vc.variant_id
  limit 1;
 if v_variant_id is null then
   raise exception 'Behavioral timestamp test requires a variant_costs fixture with last_purchase_cost';
 end if;
 v_base := erp.base_currency_id();
 update public.variant_costs
    set last_purchase_cost = v_cost
  where variant_id = v_variant_id;
 insert into public.variant_market_costs
   (variant_id,input_amount,input_currency_id,cost_base,exchange_rate,reason,created_by,created_at)
 values
   (v_variant_id,v_cost,v_base,v_cost,1,'PRICE-FIX-1 rollback test',v_uid,clock_timestamp())
 returning created_at into v_market_at;
 update public.variant_costs
    set last_purchase_cost = v_cost
  where variant_id = v_variant_id;
 select vc.last_purchase_cost_at into v_after
   from public.variant_costs vc where vc.variant_id = v_variant_id;
 if v_after is null or v_after <= v_market_at then
   raise exception 'Same-value purchase after market observation must become newer (market %, purchase %)', v_market_at, v_after;
 end if;
 update public.variant_costs
    set last_purchase_cost = null
  where variant_id = v_variant_id;
 if (select vc.last_purchase_cost_at from public.variant_costs vc where vc.variant_id = v_variant_id) is not null then
   raise exception 'Null last_purchase_cost must clear its timestamp';
 end if;

end $test$;
rollback;
