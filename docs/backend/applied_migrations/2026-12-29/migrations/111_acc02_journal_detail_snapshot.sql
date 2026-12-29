do $baseline$ begin
 assert to_regprocedure('public.get_journal_detail(bigint)') is null;
 assert exists(select 1 from pg_policies where schemaname='public' and tablename='journal_entries' and policyname='p_read');
 assert exists(select 1 from pg_policies where schemaname='public' and tablename='journal_entry_lines' and policyname='p_read');
end $baseline$;

create function public.get_journal_detail(p_journal bigint) returns jsonb
language sql stable security invoker set search_path='' as $detail$
with doc as materialized (
  select j.* from public.journal_entries j where j.id=p_journal
), lines as materialized (
  select l.id,l.debit_base,l.credit_base,jsonb_build_object(
    'id',l.id,'description',l.description,
    'account',case when a.id is not null then jsonb_build_object('id',a.id,'code',a.code,'name',a.name) end,
    'party',case when p.id is not null then jsonb_build_object('id',p.id,'name',p.name) end,
    'currency',case when c.id is not null then jsonb_build_object('id',c.id,'code',c.code) end,
    'debit',l.debit,'credit',l.credit,'exchange_rate',l.exchange_rate,
    'debit_base',l.debit_base,'credit_base',l.credit_base) item
  from doc j join public.journal_entry_lines l on l.journal_entry_id=j.id
  left join public.gl_accounts a on a.id=l.gl_account_id
  left join public.parties p on p.id=l.party_id
  left join public.currencies c on c.id=l.currency_id
), source_candidate as (
    select 'SALE'::text kind,d.id,d.invoice_number::text label,array(select distinct i.warehouse_id from public.sale_items i where i.sale_id=d.id) warehouse_ids
    from doc j join public.sales d on d.id=j.source_id where j.source_type='SALE' and erp.has_permission('sales.view')
    union all
    select 'PURCHASE'::text kind,d.id,d.invoice_number::text label,array(select distinct i.warehouse_id from public.purchase_invoice_items i where i.purchase_invoice_id=d.id) warehouse_ids
    from doc j join public.purchase_invoices d on d.id=j.source_id where j.source_type='PURCHASE' and erp.has_permission('purchasing.view')
    union all
    select 'SALES_RETURN'::text kind,d.id,d.return_number::text label,array[d.warehouse_id] warehouse_ids
    from doc j join public.sales_returns d on d.id=j.source_id where j.source_type='SALES_RETURN' and erp.has_permission('sales.view')
    union all
    select 'PURCHASE_RETURN'::text kind,d.id,d.return_number::text label,array[d.warehouse_id] warehouse_ids
    from doc j join public.purchase_returns d on d.id=j.source_id where j.source_type='PURCHASE_RETURN' and erp.has_permission('purchasing.view')
    union all
    select 'STOCK_ADJ'::text kind,d.id,d.adjustment_number::text label,array[d.warehouse_id] warehouse_ids
    from doc j join public.stock_adjustments d on d.id=j.source_id where j.source_type='STOCK_ADJ' and erp.has_permission('inventory.view')
    union all
    select 'TRANSFER_SHIP'::text kind,d.id,d.transfer_number::text label,array[d.from_warehouse_id] warehouse_ids
    from doc j join public.stock_transfers d on d.id=j.source_id where j.source_type='TRANSFER_SHIP' and erp.has_permission('inventory.view')
    union all
    select 'TRANSFER_RECEIVE'::text kind,d.id,d.transfer_number::text label,array[d.to_warehouse_id] warehouse_ids
    from doc j join public.stock_transfers d on d.id=j.source_id where j.source_type='TRANSFER_RECEIVE' and erp.has_permission('inventory.view')
    union all
    select 'EXPENSE'::text kind,d.id,d.reference_number::text label,array[]::bigint[] warehouse_ids
    from doc j join public.expenses d on d.id=j.source_id where j.source_type='EXPENSE' and erp.has_permission('finance.view')
    union all
    select 'PAYMENT'::text kind,d.id,d.reference_number::text label,array[]::bigint[] warehouse_ids
    from doc j join public.payments d on d.id=j.source_id where j.source_type='PAYMENT' and erp.has_permission('finance.view')
    union all
    select 'BALANCE_ADJ'::text kind,d.id,d.adjustment_number::text label,array[]::bigint[] warehouse_ids
    from doc j join public.balance_adjustments d on d.id=j.source_id where j.source_type='BALANCE_ADJ' and erp.has_permission('finance.view')
    union all
    select 'MONEY_TRANSFER'::text kind,d.id,null::text label,array[]::bigint[] warehouse_ids
    from doc j join public.money_transfers d on d.id=j.source_id where j.source_type='MONEY_TRANSFER' and erp.has_permission('finance.view')
    union all
    select 'CASH_RECON'::text kind,d.id,null::text label,array[]::bigint[] warehouse_ids
    from doc j join public.cash_reconciliations d on d.id=j.source_id where j.source_type='CASH_RECON' and erp.has_permission('finance.view')
)
select jsonb_build_object(
  'journal',jsonb_build_object('id',j.id,'entry_number',j.entry_number,'entry_date',j.entry_date,
    'description',j.description,'status',j.status,'source_type',j.source_type,'posted_at',j.posted_at,
    'branch',case when b.id is not null then jsonb_build_object('id',b.id,'name',b.name) end,
    'fiscal_period',case when f.id is not null then jsonb_build_object('id',f.id,'name',f.name,'status',f.status) end,
    'posted_by',case when u.id is not null then jsonb_build_object('id',u.id,'username',u.username) end,
    'reversal_of_id',p.id,'reversal_id',r.id),
  'source',(select jsonb_build_object('type',s.kind,'id',s.id,'reference',s.label,
      'warehouses',coalesce((select jsonb_agg(jsonb_build_object('id',w.id,'name',w.name) order by w.id)
         from public.warehouses w where w.id=any(s.warehouse_ids)),'[]'::jsonb))
     from source_candidate s limit 1),
  'lines',(select coalesce(jsonb_agg(item order by id),'[]'::jsonb) from lines),
  'totals',(select jsonb_build_object('line_count',count(*),'debit_base',coalesce(sum(debit_base),0),
    'credit_base',coalesce(sum(credit_base),0),
    'base_currency',(select jsonb_build_object('id',c.id,'code',c.code) from public.currencies c where c.is_base limit 1)) from lines)
)
from doc j left join public.branches b on b.id=j.branch_id
left join public.fiscal_periods f on f.id=j.fiscal_period_id
left join public.users u on u.id=j.posted_by
left join public.journal_entries p on p.id=j.reversal_of_id
left join public.journal_entries r on r.reversal_of_id=j.id and r.status='POSTED';
$detail$;
revoke execute on function public.get_journal_detail(bigint) from public,anon;
grant execute on function public.get_journal_detail(bigint) to authenticated,service_role;
notify pgrst,'reload schema';
