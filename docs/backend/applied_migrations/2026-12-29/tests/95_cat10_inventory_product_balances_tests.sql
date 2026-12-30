-- In a disposable DB, configure request.jwt.claim.sub and request.jwt.claims
-- for an inventory.view actor with partial warehouse access. Supply a visible
-- product ID and one warehouse ID outside its scope in the settings below.
begin read only;
set local role authenticated;
do $test$
declare
  product bigint := nullif(current_setting('cat10.test.inventory_product', true), '')::bigint;
  hidden_warehouse bigint := nullif(current_setting('cat10.test.hidden_warehouse', true), '')::bigint;
  summary jsonb;
  page jsonb;
  partitions jsonb;
  expected_rows bigint;
begin
  if product is null or hidden_warehouse is null then
    raise exception 'Supply cat10.test.inventory_product and cat10.test.hidden_warehouse';
  end if;
  if has_function_privilege('anon', 'public.get_inventory_product_balances(jsonb)', 'execute') then
    raise exception 'Anonymous execution is not allowed';
  end if;
  if erp.can_access_warehouse(hidden_warehouse) then
    raise exception 'The hidden warehouse fixture must be outside the actor scope';
  end if;
  select count(*) into expected_rows from public.v_stock_available s
    where s.product_id=product and erp.can_access_warehouse(s.warehouse_id);
  if expected_rows=0 then
    raise exception 'The product fixture must have a visible balance';
  end if;
  summary := public.get_inventory_product_balances(jsonb_build_object('product_id',product));
  page := public.get_inventory_product_balances(
    jsonb_build_object('mode','variants','product_id',product,'limit',1)
  );
  if (summary->>'count')::bigint is distinct from 1::bigint
    or (summary#>>'{rows,0,balance_count}')::bigint is distinct from expected_rows
    or (page->>'count')::bigint is distinct from expected_rows
    or jsonb_array_length(page->'rows') is distinct from 1
    or (page->'rows'->0) ? 'unit_cost' then
    raise exception 'Incorrect authorized product/child pagination: %, %',summary,page;
  end if;
  partitions := (
    select jsonb_agg(t.available order by t.unit_id nulls last, t.unknown)
    from (
      select v.unit_id, case when v.unit_id is null then b.variant_id end as unknown,
        sum(b.quantity_available)::text as available
      from public.v_stock_available b
      join public.product_variants v on v.id=b.variant_id
      where b.product_id=product and erp.can_access_warehouse(b.warehouse_id)
      group by v.unit_id, case when v.unit_id is null then b.variant_id end
    ) t
  );
  if jsonb_path_query_array(summary, '$.rows[0].quantities[*].quantity_available') is distinct from partitions then
    raise exception 'Product totals must stay within each authorized unit partition';
  end if;
  if public.get_inventory_product_balances(
    jsonb_build_object('warehouse_ids',jsonb_build_array(hidden_warehouse))
  ) is distinct from '{"count":0,"rows":[]}'::jsonb then
    raise exception 'A warehouse filter must not disclose unauthorized balances';
  end if;
end
$test$;
rollback;
