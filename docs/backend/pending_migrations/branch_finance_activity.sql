-- Read-only dashboard. Apply only after the role and reconciliation tests.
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
  v_limited boolean := false;
begin
  if auth.uid() is null or p_branch is null
     or erp.can_access_branch(p_branch, false) is not true then
    raise exception 'Branch denied' using errcode = '42501';
  end if;
  if p_topic is null or p_topic not in ('income','movement','stock','vouchers','balances')
     or p_from is null or p_through is null or p_through < p_from
     or p_through - p_from > 365 then
    raise exception 'Invalid period or topic' using errcode = '22023';
  end if;
  v_tz := coalesce(erp.get_setting('TIMEZONE'), 'Asia/Damascus');
  if p_topic in ('income','vouchers','balances') then
    -- Do not infer the amounts hidden before the cashier finishes counting.
    select exists (
      select 1 from public.pos_sessions s
      join public.pos_terminals t on t.id = s.pos_terminal_id
      where s.cashier_user_id = auth.uid() and s.status = 'OPEN'
        and t.branch_id = p_branch and erp.pos_hide_uncounted(s.id)
    ) into v_limited;
  end if;
  if p_topic = 'balances' then
    -- Keep the A-76 gate on both sides. The invoker view excludes hidden tills.
    if erp.is_super_admin() is not true then
      raise exception 'Balance access denied' using errcode = '42501';
    end if;
    select jsonb_agg(to_jsonb(d) order by d.currency_id,d.type,d.id)
      into v_rows
    from (
      select v.financial_account_id as id,v.type,v.currency_id,v.balance::text as amount,
        concat_ws(' · ',nullif(coalesce(b.name,c.name),v.name),v.name) as label
      from public.v_financial_account_balances v
      join public.financial_accounts a on a.id=v.financial_account_id
      left join public.bank_accounts ba on ba.id=a.bank_account_id and ba.branch_id=p_branch
      left join public.banks b on b.id=ba.bank_id
      left join public.cashbox_accounts ca on ca.id=a.cashbox_account_id
      left join public.cashboxes c on c.id=ca.cashbox_id and c.branch_id=p_branch
      where v.branch_id=p_branch and a.branch_id=p_branch
    ) d;
  elsif p_topic = 'vouchers' then
    if erp.has_permission('finance.payments') is not true or
       erp.has_any_permission(array['finance.view','finance.manage','accounting.view']) is not true then
      raise exception 'Voucher access denied' using errcode = '42501';
    end if;
    -- Office voucher lines, grouped by the same business day as D1.
    select jsonb_agg(to_jsonb(d) order by d.day desc,d.currency_id,d.direction,d.reversal)
      into v_rows
    from (
      select (p.payment_date at time zone v_tz)::date as day, l.currency_id,
        l.direction, p.reversal_of_payment_id is not null as reversal,
        sum(l.amount)::text as amount
      from public.payments p join public.payment_lines l on l.payment_id = p.id
      where p.branch_id = p_branch and p.status = 'POSTED'
        and p.payment_type in ('SUPPLIER_PAYMENT','CUSTOMER_RECEIPT','REFUND')
        and p.payment_date >= (p_from::timestamp at time zone v_tz)
        and p.payment_date < ((p_through + 1)::timestamp at time zone v_tz)
      group by 1,2,3,4
    ) d;
  elsif p_topic = 'income' then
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
      select f.warehouse_id as warehouse, f.kind, nullif(btrim(u.symbol),'') as unit,
        case when nullif(btrim(u.symbol),'') is null then f.variant_id end as unresolved_variant,
        sum(f.qty)::text as qty
      from facts f
      left join public.product_variants v on v.id = f.variant_id
      left join public.units u on u.id = v.unit_id
      group by f.warehouse_id, f.kind, u.id, u.symbol, 4
    )
    select jsonb_agg(to_jsonb(g) order by warehouse,kind,unit,unresolved_variant) into v_rows from grouped g;
  end if;
  return jsonb_build_object('branch',p_branch,'topic',p_topic,
    'base',v_base,'limited',v_limited,'rows',coalesce(v_rows,'[]'::jsonb));
end;
$$;
revoke all on function public.branch_finance_activity(bigint,text,date,date,bigint[])
  from public, anon, service_role;
grant execute on function public.branch_finance_activity(bigint,text,date,date,bigint[]) to authenticated;
notify pgrst, 'reload schema';
commit;
