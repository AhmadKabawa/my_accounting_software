-- B-77: read-only preview of set_variants_cost in any active currency. Test project only.
-- Applied to test project mgtkjmkaydqrugvhplci as migration 20261223215856.
-- Mirrors set_variants_cost validation and set_variant_cost arithmetic:
--   new = round(p_cost * erp.resolve_rate(currency), 4); delta = sum per branch of round((new-old)*qty, 4).
-- SECURITY DEFINER like preview_cost_change: valuation spans all branches, gated by costs.manage.
begin;
create or replace function public.preview_variants_cost(
  p_variant_ids bigint[], p_cost numeric, p_currency bigint
)
returns table(variant_id bigint, quantity_on_hand numeric, old_average_cost numeric,
  new_average_cost numeric, valuation_delta numeric,
  base_currency_id bigint, exchange_rate numeric, rate_date timestamptz)
language plpgsql stable security definer set search_path to '' as $$
declare
  v_ids bigint[];
  v_count integer;
  v_products integer;
  v_base bigint;
  v_rate numeric;
  v_rate_date timestamptz;
  v_new numeric;
begin
  if auth.uid() is null then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Login required');
  end if;
  perform erp.require_perm(array['costs.manage']);
  if p_variant_ids is null or cardinality(p_variant_ids)=0 or cardinality(p_variant_ids)>500
     or array_position(p_variant_ids,null) is not null or p_cost is null or p_cost<0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid cost preview');
  end if;
  select array_agg(distinct x.id order by x.id) into v_ids from unnest(p_variant_ids) x(id);
  select count(*), count(distinct v.product_id) into v_count, v_products
  from public.product_variants v where v.id=any(v_ids);
  if v_count<>cardinality(v_ids) or v_products<>1
     or not exists(select 1 from public.currencies c where c.id=p_currency and c.is_active) then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid variant or currency in cost preview');
  end if;
  -- erp.period_for may create a missing fiscal year (a write), so only test existing periods.
  -- A missing period is created OPEN by the execution path, so it is not an error here.
  if exists(select 1 from public.fiscal_periods f
            where current_date between f.start_date and f.end_date and f.status<>'OPEN') then
    perform erp.raise_err('ERP08','PERIOD_CLOSED','Accounting period closed');
  end if;

  v_base := erp.base_currency_id();
  v_rate := erp.resolve_rate(p_currency, null, now());  -- raises ERP15
  if p_currency <> v_base then
    select e.rate_date into v_rate_date
    from public.exchange_rates e
    where e.is_approved and e.rate_date<=now()
      and ((e.from_currency_id=p_currency and e.to_currency_id=v_base)
        or (e.from_currency_id=v_base and e.to_currency_id=p_currency))
    order by e.rate_date desc limit 1;
  end if;
  v_new := round(p_cost * v_rate, 4);

  return query
  with facts as (
    select i.id,
      erp.variant_cost_base(i.id) as old_avg,
      coalesce((select sum(b.quantity_on_hand) from public.inventory_balances b
                where b.variant_id=i.id),0)::numeric as qty
    from unnest(v_ids) i(id)
  )
  select f.id, f.qty, f.old_avg, v_new,
    case
      when f.old_avg is null then null::numeric
      when v_new = f.old_avg then 0::numeric
      else coalesce((
        select sum(round((v_new - f.old_avg) * q.qty, 4))
        from (select sum(ib.quantity_on_hand) as qty
              from public.inventory_balances ib
              join public.warehouses w on w.id=ib.warehouse_id
              where ib.variant_id=f.id and ib.quantity_on_hand>0
              group by w.branch_id) q), 0)::numeric
    end,
    v_base, v_rate, v_rate_date
  from facts f order by f.id;
end $$;
revoke all on function public.preview_variants_cost(bigint[],numeric,bigint) from public, anon;
grant execute on function public.preview_variants_cost(bigint[],numeric,bigint) to authenticated;
notify pgrst,'reload schema';
commit;
