-- Candidate only. Review in a disposable ERP database before deployment.
begin;
create function public.branch_finance_activity(
  p_branch bigint, p_topic text, p_from date, p_through date, p_warehouses bigint[]
) returns jsonb
language plpgsql stable security invoker set search_path = ''
as $$
declare
  v_base bigint;
  v_rows jsonb;
  v_tz text;
  v_sold boolean;
  v_bought boolean;
begin
  if auth.uid() is null or p_branch is null
     or erp.can_access_branch(p_branch, false) is not true then
    raise exception 'Branch denied' using errcode = '42501';
  end if;
  if p_topic is null or p_topic not in ('income','movement','stock')
     or p_from is null or p_through is null or p_through < p_from
     or p_through - p_from > 365 then
    raise exception 'Invalid period or topic' using errcode = '22023';
  end if;
  if p_topic = 'income' then
    if erp.has_permission('accounting.view') is not true
       or erp.has_permission('reports.view') is not true
       or erp.has_permission('costs.view') is not true then
      raise exception 'Income denied' using errcode = '42501';
    end if;
    select id into strict v_base from public.currencies where is_base;
    -- Match preview_year_closing including the original entry on reversal.
    select jsonb_agg(to_jsonb(d) order by d.day desc) into v_rows
    from (
      select j.entry_date as day,
        coalesce(sum(l.credit_base - l.debit_base)
          filter (where a.account_type = 'REVENUE'),0)::text as revenue,
        coalesce(sum(l.debit_base - l.credit_base)
          filter (where a.account_type = 'EXPENSE'),0)::text as expense
      from public.journal_entries j
      join public.journal_entry_lines l on l.journal_entry_id = j.id
      join public.gl_accounts a on a.id = l.gl_account_id
      where j.branch_id = p_branch and j.entry_date between p_from and p_through
        and j.status in ('POSTED','REVERSED')
        and j.source_type is distinct from 'YEAR_CLOSE'
        and a.account_type in ('REVENUE','EXPENSE')
      group by j.entry_date
    ) d;
  else
    if erp.has_permission('inventory.view') is not true
       or coalesce(cardinality(p_warehouses),0) = 0
       or exists (
         select 1 from unnest(p_warehouses) x(id)
         where not exists (
           select 1 from public.warehouses w
           where w.id = x.id and w.branch_id = p_branch
             and erp.can_access_warehouse(w.id, false)
         )
       ) then
      raise exception 'Warehouse denied' using errcode = '42501';
    end if;
    v_sold := erp.has_permission('sales.view') is true;
    v_bought := erp.has_permission('purchasing.view') is true;
    if p_topic = 'movement' and not (v_sold or v_bought) then
      raise exception 'Movements denied' using errcode = '42501';
    end if;
    v_tz := coalesce(erp.get_setting('TIMEZONE'), 'Asia/Damascus');
    with facts as (
      select b.warehouse_id, b.variant_id, 'stock'::text as kind, b.quantity_on_hand as qty
      from public.inventory_balances b
      where p_topic = 'stock' and b.warehouse_id = any(p_warehouses)
        and b.quantity_on_hand <> 0
      union all
      select m.warehouse_id, m.variant_id,
        case when m.movement_type = 'SALE_OUT' then 'sold' else 'purchased' end,
        m.quantity
      from public.stock_movements m
      where p_topic = 'movement' and m.warehouse_id = any(p_warehouses)
        and ((v_sold and m.movement_type = 'SALE_OUT')
          or (v_bought and m.movement_type = 'PURCHASE_IN'))
        and m.movement_date >= (p_from::timestamp at time zone v_tz)
        and m.movement_date < ((p_through + 1)::timestamp at time zone v_tz)
    ), grouped as (
      select f.warehouse_id as warehouse, f.kind, u.symbol as unit,
        sum(f.qty)::text as qty
      from facts f
      left join public.product_variants v on v.id = f.variant_id
      left join public.units u on u.id = v.unit_id
      group by f.warehouse_id, f.kind, u.id, u.symbol
    )
    select jsonb_agg(to_jsonb(g) order by warehouse,kind,unit) into v_rows from grouped g;
    if exists (select 1 from jsonb_array_elements(v_rows) r
               where nullif(btrim(r->>'unit'),'') is null) then
      raise exception 'Unresolved stock unit' using errcode = '22023';
    end if;
  end if;
  return jsonb_build_object('branch',p_branch,'topic',p_topic,
    'base',v_base,'rows',coalesce(v_rows,'[]'::jsonb));
end;
$$;
revoke all on function public.branch_finance_activity(bigint,text,date,date,bigint[])
  from public, anon, service_role;
grant execute on function public.branch_finance_activity(bigint,text,date,date,bigint[]) to authenticated;
notify pgrst, 'reload schema';
commit;
