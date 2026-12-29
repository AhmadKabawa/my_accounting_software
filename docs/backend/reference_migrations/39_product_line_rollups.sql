-- B9: product-first display aggregates. Test project only.
-- Invoker preserves table/column grants and RLS. No writes or pricing changes.
create or replace function public.get_product_rollups(
  p_product_ids bigint[], p_measures text[], p_branch bigint default null
)
returns table(product_id bigint, measure text, currency_id bigint,
  unit_id bigint, price_list_id bigint, minimum text, maximum text,
  distinct_count bigint, total text, missing_count bigint,
  variant_count bigint, out_of_stock_count bigint)
language plpgsql stable security invoker set search_path to '' as $$
declare
  v_list bigint;
  v_currency bigint;
begin
  if auth.uid() is null or not erp.has_any_permission(array[
    'catalog.view','catalog.manage','sales.view','pricing.manage',
    'costs.view','inventory.view','purchasing.view']) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Product rollup access denied');
  end if;
  if p_product_ids is null or cardinality(p_product_ids)>50
     or array_position(p_product_ids,null) is not null
     or p_measures is null or array_position(p_measures,null) is not null
     or not p_measures <@ array['price','quantity','average_cost','last_purchase_cost']::text[] then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid product rollup request');
  end if;
  if p_branch is not null and not erp.can_access_branch(p_branch) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Branch access denied');
  end if;

  -- Price is scoped to the default allowed price list for the selected branch.
  -- No arbitrary list fallback; no price or quantity without a known branch.
  if p_branch is not null and 'price'=any(p_measures)
      and erp.has_any_permission(array['sales.view','pricing.manage']) then
    select l.price_list_id,l.currency_id into v_list,v_currency
    from public.get_allowed_price_lists(p_branch,null,null) l
    where l.is_default order by l.price_list_id limit 1;
    if v_list is not null then
      return query
      with facts as (
        select v.product_id, v.id, rp.amount
        from public.product_variants v
        left join lateral public.resolve_price(v.id,v_list,v_currency,now()) rp on true
        where v.product_id=any(p_product_ids) and v.is_active
      )
      select f.product_id,'price'::text,v_currency,null::bigint,v_list,
        min(f.amount)::text,max(f.amount)::text,count(distinct f.amount),
        null::text,count(*) filter(where f.amount is null),count(*),0::bigint
      from facts f group by f.product_id;
    end if;
  end if;

  if erp.has_permission('costs.view') then
    return query
      with facts as (
        select v.product_id,c.currency_id,
          m.measure,m.amount
        from public.product_variants v
        left join public.variant_costs c on c.variant_id=v.id
        cross join lateral (values ('average_cost'::text,c.average_cost),
          ('last_purchase_cost'::text,c.last_purchase_cost)) m(measure,amount)
        where v.product_id=any(p_product_ids) and v.is_active and m.measure=any(p_measures)
      )
      select f.product_id,f.measure,f.currency_id,null::bigint,null::bigint,
        min(f.amount)::text,max(f.amount)::text,count(distinct f.amount),
        null::text,count(*) filter(where f.amount is null),count(*),0::bigint
      from facts f group by f.product_id,f.measure,f.currency_id;
  end if;

  if p_branch is not null and 'quantity'=any(p_measures)
     and erp.has_permission('inventory.view')
     and exists(select 1 from public.warehouses w
       where w.branch_id=p_branch and w.is_active and erp.can_access_warehouse(w.id)) then
    return query
      with facts as (
        select v.product_id,v.unit_id, q.amount
        from public.product_variants v
        left join lateral (
          select sum(b.quantity_on_hand) amount
          from public.inventory_balances b join public.warehouses w on w.id=b.warehouse_id
          where b.variant_id=v.id and w.branch_id=p_branch and w.is_active
            and erp.can_access_warehouse(w.id)
        ) q on true
        where v.product_id=any(p_product_ids) and v.is_active
      )
      select f.product_id,'quantity'::text,null::bigint,f.unit_id,null::bigint,
        min(f.amount)::text,max(f.amount)::text,count(distinct f.amount),
        sum(f.amount)::text,count(*) filter(where f.amount is null),count(*),
        count(*) filter(where f.amount<=0)
      from facts f group by f.product_id,f.unit_id;
  end if;
end $$;
revoke all on function public.get_product_rollups(bigint[],text[],bigint) from public,anon;
grant execute on function public.get_product_rollups(bigint[],text[],bigint) to authenticated;
notify pgrst,'reload schema';
