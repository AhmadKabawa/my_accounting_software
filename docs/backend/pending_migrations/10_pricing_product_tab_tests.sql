-- Rollback-only regression checks for 10_pricing_product_tab.sql.
-- Run on an isolated database after applying migration 09 then migration 10.
-- Uses existing catalog fixtures; all writes are rolled back.
begin;

do $test$
declare
  v_list bigint;
  v_currency bigint;
  v_variant bigint;
  v_variant2 bigint;
  v_variant_stock bigint;
  v_variant_empty bigint;
  v_future_count integer;
  v_closed integer;
  v_deleted integer;
  v_updated integer;
  v_zero_rejected boolean := false;
  v_price numeric;
  v_qty numeric;
  v_old numeric;
  v_new numeric;
  v_delta numeric;
  v_preview_rows integer;
  v_preview_distinct integer;
  v_preview_mismatches integer;
  v_has_cost_guard boolean;
  v_has_no_rate_handler boolean;
  v_has_product_scope_path boolean;
  v_cost_rows_before integer;
  v_adjustments_before integer;
  v_rule_product bigint;
  v_rule_list bigint;
begin
  select id, currency_id into v_list, v_currency
    from public.price_lists where is_active order by id limit 1;
  if v_list is null then raise exception 'Test requires an active price list'; end if;

  select v.id into v_variant
    from public.product_variants v
   where exists (select 1 from public.products p where p.id=v.product_id)
   order by v.id limit 1;
  if v_variant is null then raise exception 'Test requires at least one product variant'; end if;
  select v.id into v_variant2
    from public.product_variants v
   where v.id <> v_variant
   order by v.id limit 1;
  if v_variant2 is null then raise exception 'Bulk price test requires two product variants'; end if;

  -- T1/T2: future price is removed, open manual price is closed, and new
  -- positive price uses the price-list currency without a currency argument.
  -- Isolate the two selected variant/list fixtures from any pre-existing
  -- current or historical rows; the surrounding transaction restores them.
  delete from public.variant_prices
   where variant_id = any(array[v_variant,v_variant2])
     and price_list_id=v_list;
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
  select x,v_list,v_currency,111,now()-interval '1 day'
    from unnest(array[v_variant,v_variant2]) x;
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
  select x,v_list,v_currency,999,now()+interval '1 day'
    from unnest(array[v_variant,v_variant2]) x;

  select updated_count, deleted_future_count
    into v_updated, v_deleted
    from public.set_variants_price(array[v_variant,v_variant2],v_list,123.45);
  if v_updated <> 2 or v_deleted < 2 then
    raise exception 'Bulk price counts mismatch: updated %, future deleted %',v_updated,v_deleted;
  end if;
  if exists(select 1 from public.variant_prices
    where variant_id = any(array[v_variant,v_variant2])
      and price_list_id=v_list and valid_from > now()) then
    raise exception 'Future price was not deleted';
  end if;
  if (select count(*) from public.variant_prices
    where variant_id = any(array[v_variant,v_variant2])
      and price_list_id=v_list and currency_id=v_currency
      and amount=123.45 and valid_from <= now() and valid_to is null) <> 2 then
    raise exception 'New manual prices were not inserted for both variants in price-list currency';
  end if;
  if (select count(*) from public.variant_prices
    where variant_id = any(array[v_variant,v_variant2])
      and price_list_id=v_list and amount=111
      and valid_to = now()) <> 2 then
    raise exception 'Previously current manual prices were not closed at transaction time';
  end if;

  -- T3: zero is rejected explicitly.
  begin
    perform * from public.set_variants_price(array[v_variant,v_variant2],v_list,0);
  exception when sqlstate 'ERP22' then
    v_zero_rejected := true;
  end;
  if not v_zero_rejected then raise exception 'Zero price was not rejected'; end if;

  -- T4: clear returns both variants to automatic resolution and also
  -- removes future manual prices that may have been scheduled after the set.
  insert into public.variant_prices(variant_id,price_list_id,currency_id,amount,valid_from)
  select x,v_list,v_currency,555,now()+interval '2 days'
    from unnest(array[v_variant,v_variant2]) x;

  select closed_count, deleted_future_count
    into v_closed, v_deleted
    from public.clear_variants_price(array[v_variant,v_variant2],v_list);
  if v_closed < 2 or v_deleted < 2 then
    raise exception 'Clear counts mismatch: closed %, future deleted %',v_closed,v_deleted;
  end if;
  if exists(select 1 from public.variant_prices
    where variant_id = any(array[v_variant,v_variant2])
      and price_list_id=v_list and valid_from > now()) then
    raise exception 'Clear did not remove future prices';
  end if;

  -- T5: preview covers a stocked variant and an unstocked variant and does not write.
  select count(*) into v_cost_rows_before from public.variant_costs;
  select count(*) into v_adjustments_before from public.cost_adjustments;
  select b.variant_id into v_variant_stock
    from public.inventory_balances b
    join public.variant_costs vc on vc.variant_id=b.variant_id
   where b.quantity_on_hand > 0
   group by b.variant_id order by b.variant_id limit 1;
  select v.id into v_variant_empty
    from public.product_variants v
   where not exists(select 1 from public.inventory_balances b
                     where b.variant_id=v.id)
   order by v.id limit 1;
  if v_variant_stock is null then
    raise exception 'Preview test requires a stocked variant with an existing average cost';
  end if;
  select count(*), count(distinct variant_id),
         count(*) filter (
           where (variant_id = v_variant_stock
                  and (quantity_on_hand <= 0 or old_average_cost is null
                       or valuation_delta is null
                       or quantity_on_hand <> coalesce((
                         select sum(b.quantity_on_hand)::numeric
                           from public.inventory_balances b
                          where b.variant_id = v_variant_stock
                       ), 0)))
              or (variant_id = v_variant_empty and quantity_on_hand <> 0)
              or variant_id not in (v_variant_stock, v_variant_empty)
              or new_average_cost is distinct from round(321.12345, 4)
         )
    into v_preview_rows, v_preview_distinct, v_preview_mismatches
    from public.preview_cost_change(
      array[v_variant_stock, v_variant_empty], 321.12345
    );
  if v_preview_rows <> 2 or v_preview_distinct <> 2 or v_preview_mismatches <> 0 then
    raise exception 'Two-variant preview must return one row per variant with correct quantities (rows %, distinct %, mismatches %)',
      v_preview_rows, v_preview_distinct, v_preview_mismatches;
  end if;
  if (select count(*) from public.variant_costs) <> v_cost_rows_before
     or (select count(*) from public.cost_adjustments) <> v_adjustments_before then
    raise exception 'Cost preview unexpectedly wrote cost or adjustment records';
  end if;

  -- T6: cost visibility is guarded in the function body; the authenticated
  -- role test below exercises the actual NULL result.
  select pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
         ilike '%erp.has_permission(''costs.view'')%'
    into v_has_cost_guard;
  if not v_has_cost_guard then raise exception 'Missing costs.view masking guard'; end if;

  -- T7: a row-local ERP15 handler must exist; the actual NO_RATE result and
  -- preservation of sibling rows are exercised in the dedicated test below.
  select pg_get_functiondef('public.get_product_pricing(bigint,bigint)'::regprocedure)
         ilike '%sqlstate ''ERP15''%'
    into v_has_no_rate_handler;
  if not v_has_no_rate_handler then raise exception 'Missing per-variant NO_RATE handler'; end if;

  -- T8: the existing price_rules table write path accepts product_id directly;
  -- no additional RPC is needed for a single-product scope.
  select
    exists (
      select 1 from information_schema.columns
       where table_schema='public' and table_name='price_rules'
         and column_name='product_id'
    )
    and exists (
      select 1 from pg_constraint
       where conrelid='public.price_rules'::regclass
         and conname='price_rules_product_id_fkey'
    )
    and exists (
      select 1 from pg_policies
       where schemaname='public' and tablename='price_rules'
         and cmd='INSERT' and with_check ilike '%pricing.manage%'
    )
    and exists (
      select 1 from public.price_rules where product_id is not null
    )
    into v_has_product_scope_path;
  if not v_has_product_scope_path then
    raise exception 'Existing price_rules product scope/FK/CRUD insert policy is not available';
  end if;

  -- Resolve a seeded product-rule fixture before switching to an identity
  -- whose RLS policy intentionally hides price_rules.
  select r.product_id, pl.id
    into v_rule_product, v_rule_list
    from public.price_rules r
    join public.price_lists pl
      on pl.is_active and (r.price_list_id is null or r.price_list_id=pl.id)
    join public.product_variants v on v.product_id=r.product_id
    join public.variant_costs vc on vc.variant_id=v.id
   where r.product_id is not null
     and r.is_active
     and r.calculation_method in ('markup','margin')
     and (case when r.cost_basis='average' then vc.average_cost else vc.last_purchase_cost end) is not null
     and not exists (
       select 1 from public.variant_prices vp
        where vp.variant_id=v.id and vp.price_list_id=pl.id
          and (vp.valid_from is null or vp.valid_from<=now())
          and (vp.valid_to is null or vp.valid_to>now())
     )
   order by r.id, pl.id, v.id
   limit 1;
  if v_rule_product is null then
    raise exception 'Permission test requires a costed product-scoped rule without a current manual price';
  end if;
  perform set_config('test.pricing_product_id',v_rule_product::text,true);
  perform set_config('test.pricing_price_list_id',v_rule_list::text,true);

  -- T9: write RPCs are authenticated-only (service_role is retained for jobs).
  if has_function_privilege('anon','public.set_variants_price(bigint[],bigint,numeric)','EXECUTE')
     or has_function_privilege('anon','public.clear_variants_price(bigint[],bigint)','EXECUTE') then
    raise exception 'Anonymous EXECUTE grant must be absent';
  end if;
  if not has_function_privilege('authenticated','public.set_variants_price(bigint[],bigint,numeric)','EXECUTE') then
    raise exception 'authenticated must be able to invoke set_variants_price';
  end if;
end
$test$;


-- Execute as an authenticated identity with no role grants. This verifies
-- permission denial and cost masking at the function boundary, not just ACL.
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
do $auth_test$
declare
  v_list bigint;
  v_product bigint;
  v_denied boolean := false;
  v_cost_visible boolean := false;
  v_rule_visible boolean := false;
  v_rule_data_visible boolean := false;
begin
  v_product := current_setting('test.pricing_product_id')::bigint;
  v_list := current_setting('test.pricing_price_list_id')::bigint;

  begin
    perform * from public.set_variants_price(array[1::bigint],v_list,10);
  exception
    when sqlstate 'ERP16' then v_denied := true;
    when insufficient_privilege then v_denied := true;
  end;
  if not v_denied then raise exception 'User without pricing.manage was not rejected'; end if;

  select
    coalesce(bool_or(last_purchase_cost is not null
                  or average_cost is not null
                  or profit_margin is not null),false),
    coalesce(bool_or(price_source='RULE'),false),
    coalesce(bool_or(price_source='RULE'
                  and (winning_rule_id is not null or winning_rule_name is not null)),false)
    into v_cost_visible, v_rule_visible, v_rule_data_visible
    from public.get_product_pricing(v_product,v_list);
  if v_cost_visible then raise exception 'Costs leaked without costs.view'; end if;
  if not v_rule_visible then raise exception 'Expected the cost rule to resolve for permission masking test'; end if;
  if v_rule_data_visible then
    raise exception 'Rule identity leaked without pricing.manage or costs.view';
  end if;
end
$auth_test$;
reset role;

-- T10: exercise a real missing exchange-rate failure. The seeded product-scoped
-- rule has a costed variant and no manual price in the SYP list. Temporarily
-- revoke the SYP/base rate inside this rollback-only transaction.
do $no_rate_test$
declare
  v_product bigint;
  v_list bigint;
  v_currency bigint;
  v_base bigint := erp.base_currency_id();
  v_rows integer;
  v_no_rate integer;
begin
  select r.product_id, pl.id, pl.currency_id
    into v_product, v_list, v_currency
    from public.price_rules r
    join public.price_lists pl
      on pl.is_active
     and (r.price_list_id is null or r.price_list_id=pl.id)
     and pl.currency_id <> v_base
    join public.product_variants v on v.product_id=r.product_id
    join public.variant_costs vc on vc.variant_id=v.id
   where r.is_active
     and r.product_id is not null
     and r.calculation_method in ('markup','margin')
     and (case when r.cost_basis='average' then vc.average_cost else vc.last_purchase_cost end) is not null
     and not exists (
       select 1 from public.variant_prices vp
        where vp.variant_id=v.id and vp.price_list_id=pl.id
          and (vp.valid_from is null or vp.valid_from<=now())
          and (vp.valid_to is null or vp.valid_to>now())
     )
   order by r.id, pl.id, v.id
   limit 1;
  if v_product is null then
    raise exception 'NO_RATE test requires an active product-scoped cost rule and a non-base active price list';
  end if;

  update public.exchange_rates
     set is_approved=false
   where is_approved
     and rate_date <= now()
     and ((from_currency_id=v_currency and to_currency_id=v_base)
       or (from_currency_id=v_base and to_currency_id=v_currency));

  select count(*), count(*) filter (where price_source='NO_RATE')
    into v_rows, v_no_rate
    from public.get_product_pricing(v_product,v_list);

  if v_rows = 0 or v_no_rate = 0 then
    raise exception 'Missing exchange rate did not return NO_RATE per affected variant (rows %, NO_RATE %)',v_rows,v_no_rate;
  end if;
  if v_rows <> (select count(*) from public.product_variants where product_id=v_product) then
    raise exception 'A missing exchange rate caused product pricing rows to be dropped';
  end if;
end
$no_rate_test$;

rollback;
