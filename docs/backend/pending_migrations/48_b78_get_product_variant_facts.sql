-- B-78: per-variant price / quantity / cost for one product. Read-only. Test project only.
-- Applied to test project mgtkjmkaydqrugvhplci as migration 20261223215908.
-- INVOKER (same as get_product_rollups) preserves grants and RLS. Masked or unknown = null, never 0.
begin;
create or replace function public.get_product_variant_facts(
  p_product bigint, p_branch bigint default null, p_price_list bigint default null
)
returns table(variant_id bigint, price numeric, price_currency_id bigint,
  quantity numeric, unit_id bigint, average_cost numeric, last_purchase_cost numeric,
  cost_currency_id bigint, is_active boolean)
language plpgsql stable security invoker set search_path to '' as $$
declare
  v_list bigint;
  v_currency bigint;
  v_can_qty boolean := false;
  v_amount numeric;
  r record;
begin
  if auth.uid() is null or not erp.has_any_permission(array[
    'catalog.view','catalog.manage','sales.view','pricing.manage',
    'costs.view','inventory.view','purchasing.view']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Variant facts access denied');
  end if;
  if p_product is null or not exists(select 1 from public.products p where p.id=p_product) then
    perform erp.raise_err('ERP22','INVALID_STATE','Product not found');
  end if;
  if p_branch is not null and not erp.can_access_branch(p_branch) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access denied');
  end if;

  -- Price list: explicit one if allowed, else the branch default (as in get_product_rollups).
  if (p_branch is not null or p_price_list is not null)
     and erp.has_any_permission(array['sales.view','pricing.manage']) then
    select l.price_list_id, l.currency_id into v_list, v_currency
    from public.get_allowed_price_lists(p_branch,null,null) l
    where case when p_price_list is null then l.is_default else l.price_list_id=p_price_list end
    order by l.price_list_id limit 1;
    if p_price_list is not null and v_list is null then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','Price list access denied');
    end if;
  end if;

  if p_branch is not null and erp.has_permission('inventory.view') then
    v_can_qty := exists(select 1 from public.warehouses w
      where w.branch_id=p_branch and w.is_active and erp.can_access_warehouse(w.id));
  end if;

  for r in
    select v.id, v.unit_id as unit, v.is_active as active, q.amount as qty,
      c.average_cost as avg_cost, c.last_purchase_cost as last_cost, c.currency_id as cost_cur
    from public.product_variants v
    left join lateral (
      select sum(b.quantity_on_hand) as amount
      from public.inventory_balances b join public.warehouses w on w.id=b.warehouse_id
      where v_can_qty and b.variant_id=v.id and w.branch_id=p_branch and w.is_active
        and erp.can_access_warehouse(w.id)
    ) q on true
    left join public.variant_costs c on c.variant_id=v.id and erp.has_permission('costs.view')
    where v.product_id=p_product
    order by v.id
  loop
    v_amount := null;
    if v_list is not null then
      begin
        select rp.amount into v_amount
        from public.resolve_price(r.id, v_list, v_currency, now()) rp;
      exception when sqlstate 'ERP15' then
        v_amount := null;  -- missing FX: price unknown, other facts stay available
      end;
    end if;
    variant_id := r.id;
    price := v_amount;
    price_currency_id := case when v_amount is null then null else v_currency end;
    quantity := r.qty;
    unit_id := case when v_can_qty then r.unit end;
    average_cost := r.avg_cost;
    last_purchase_cost := r.last_cost;
    cost_currency_id := r.cost_cur;
    is_active := r.active;
    return next;
  end loop;
end $$;
revoke all on function public.get_product_variant_facts(bigint,bigint,bigint) from public, anon;
grant execute on function public.get_product_variant_facts(bigint,bigint,bigint) to authenticated;
notify pgrst,'reload schema';
commit;
