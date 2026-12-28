begin;

create function erp.pos_history_rows()
returns table(
  pos_session_id bigint,pos_terminal_id bigint,terminal_code text,terminal_name text,
  branch_id bigint,cashier_user_id uuid,cashier_username text,status text,
  opened_at timestamptz,closed_at timestamptz,invoices_count bigint,can_view_balances boolean
)
language sql stable security definer set search_path to ''
as $$
  select v.pos_session_id,v.pos_terminal_id,v.terminal_code::text,t.name::text,
    v.branch_id,v.cashier_user_id,v.cashier_username::text,v.status::text,
    v.opened_at,v.closed_at,v.invoices_count,
    v.status='OPEN' and v.cashier_user_id<>auth.uid() and
      (erp.has_permission('pos.manage') or erp.has_permission('accounting.post'))
  from public.v_pos_session_summary v
  join public.pos_terminals t on t.id=v.pos_terminal_id and t.branch_id=v.branch_id
  where auth.uid() is not null and erp.can_access_branch(v.branch_id,false)
    and (
      (v.cashier_user_id=auth.uid() and erp.has_permission('pos.session'))
      or erp.has_permission('pos.manage') or erp.has_permission('accounting.post')
    )
$$;

create function public.pos_shift_history(p_query jsonb default '{}') returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare
  search text:=lower(btrim(coalesce(p_query->>'search','')));
  ordering text:=coalesce(p_query->>'sort','opened_desc');
  from_date date:=nullif(p_query->>'from','')::date;
  through_date date:=nullif(p_query->>'through','')::date;
  cashier uuid:=nullif(p_query->>'cashier_id','')::uuid;
  terminal bigint:=nullif(p_query->>'terminal_id','')::bigint;
  requested_status text:=nullif(p_query->>'status','');
  page_size integer:=coalesce((p_query->>'limit')::integer,25);
  page_offset integer:=coalesce((p_query->>'offset')::integer,0);
  result jsonb;
begin
  if auth.uid() is null or not (erp.has_permission('pos.session') or
    erp.has_permission('pos.manage') or erp.has_permission('accounting.post')) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift history unavailable');
  end if;
  if ordering not in ('opened_desc','opened_asc','closed_desc','closed_asc')
     or (requested_status is not null and requested_status not in ('OPEN','CLOSED'))
     or from_date>through_date or page_size not between 1 and 100 or page_offset<0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid shift history query');
  end if;

  with matching as (
    select r.* from erp.pos_history_rows() r
    where (cashier is null or r.cashier_user_id=cashier)
      and (terminal is null or r.pos_terminal_id=terminal)
      and (requested_status is null or r.status=requested_status)
      and (from_date is null or erp.local_date(r.opened_at)>=from_date)
      and (through_date is null or erp.local_date(r.opened_at)<=through_date)
      and (search='' or strpos(lower(coalesce(r.cashier_username,'')),search)>0
        or strpos(lower(r.terminal_name),search)>0 or strpos(lower(r.terminal_code),search)>0)
  ), ranked as (
    select matching.*,row_number() over(order by
      case when ordering='opened_desc' then opened_at end desc,
      case when ordering='opened_asc' then opened_at end,
      case when ordering='closed_desc' then closed_at end desc nulls last,
      case when ordering='closed_asc' then closed_at end nulls last,
      pos_session_id desc) rn
    from matching
  )
  select jsonb_build_object(
    'total_count',(select count(*) from matching),
    'open_count',(select count(*) from matching where status='OPEN'),
    'rows',coalesce(jsonb_agg(to_jsonb(ranked)-'rn' order by rn),'[]'::jsonb)
  ) into result from ranked where rn>page_offset and rn<=page_offset::bigint+page_size;
  return result;
end $$;

create function public.pos_shift_history_options(
  p_kind text,p_search text default '',p_offset integer default 0
) returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare result jsonb;
begin
  if p_kind is null or p_kind not in ('cashier','terminal') or p_offset is null or p_offset<0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid shift selector query');
  end if;
  with options as (
    select distinct case when p_kind='cashier' then cashier_user_id::text else pos_terminal_id::text end id,
      case when p_kind='cashier' then coalesce(cashier_username,cashier_user_id::text) else terminal_name end label
    from erp.pos_history_rows()
  ), matched as (
    select id,label from options where strpos(lower(label),lower(btrim(coalesce(p_search,''))))>0
      or btrim(coalesce(p_search,''))=''
  ), paged as (
    select id,label from matched order by lower(label),id limit 30 offset p_offset
  )
  select jsonb_build_object('total_count',(select count(*) from matched),
    'rows',coalesce(jsonb_agg(to_jsonb(paged) order by lower(label),id),'[]'::jsonb))
  into result from paged;
  return result;
end $$;

create function public.pos_shift_history_entry(p_session bigint) returns jsonb
language sql stable security definer set search_path to ''
as $$
  select coalesce((select to_jsonb(r) from erp.pos_history_rows() r
    where r.pos_session_id=p_session),'{}'::jsonb)
$$;

create function public.pos_closed_shift_detail(p_session bigint) returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare
  session jsonb:=public.pos_shift_history_entry(p_session);
  branch bigint;
  result jsonb;
begin
  if session='{}'::jsonb then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift unavailable');
  end if;
  if session->>'status' is distinct from 'CLOSED' then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift is not closed');
  end if;
  branch:=(session->>'branch_id')::bigint;

  with movements as (
    select f.*,case when a.type='CASH' then 'CASH' else coalesce(l.payment_method,'OTHER') end method,
      p.payment_type,l.line_type,p.id payment_id
    from public.financial_transactions f
    join public.financial_accounts a on a.id=f.financial_account_id
    left join public.payment_lines l on l.id=f.source_payment_line_id
    left join public.payments p on p.id=l.payment_id and p.branch_id=branch
    where f.pos_session_id=p_session
  ), opening as (
    select b.currency_id,b.opening_amount::text amount
    from public.pos_session_balances b where b.pos_session_id=p_session
  ), receipts as (
    select m.currency_id,m.financial_account_id account_id,m.method,
      sum(case when m.direction='IN' then m.amount else -m.amount end)::text amount
    from movements m
    where m.payment_type='CUSTOMER_RECEIPT'
      and m.line_type is distinct from 'CHANGE_GIVEN'
    group by m.currency_id,m.financial_account_id,m.method
  ), linked_returns as (
    select distinct r.id,r.return_number label,r.refund_payment_id
    from public.sales_returns r join movements m on m.payment_id=r.refund_payment_id
    where r.branch_id=branch and r.refund_method='CASH_REFUND' and r.status='POSTED'
      and m.payment_type='REFUND'
  ), refund_totals as (
    select m.currency_id,m.financial_account_id account_id,m.method,
      sum(case when m.direction='OUT' then m.amount else -m.amount end)::text amount
    from movements m join linked_returns r on r.refund_payment_id=m.payment_id
    group by m.currency_id,m.financial_account_id,m.method
  ), linked_expenses as (
    select e.id,coalesce(e.reference_number,k.name) label
    from movements m
    join public.expenses e on e.id=m.source_expense_id and e.branch_id=branch
    join public.expense_categories k on k.id=e.expense_category_id
    where e.reversal_of_id is null and e.status in ('POSTED','REVERSED')
  ), expenses as (
    select m.currency_id,m.financial_account_id account_id,m.method,
      sum(case when m.direction='OUT' then m.amount else -m.amount end)::text amount
    from movements m join public.expenses e on e.id=m.source_expense_id and e.branch_id=branch
    where m.transaction_type='EXPENSE'
    group by m.currency_id,m.financial_account_id,m.method
  ), reconciliations as (
    select r.id,a.currency_id,a.id account_id,r.count_date,r.status,r.reason,r.reversal_of_id,
      r.expected_amount::text expected,r.counted_amount::text counted,r.difference_amount::text difference
    from public.cash_reconciliations r
    join public.financial_accounts a on a.id=r.financial_account_id
    left join public.cash_reconciliations source on source.id=r.reversal_of_id
    where r.status in ('POSTED','REVERSED')
      and (r.pos_session_id=p_session or source.pos_session_id=p_session)
  ), documents as (
    select 'SALE'::text type,s.id,s.invoice_number label from public.sales s
    where s.pos_session_id=p_session and s.branch_id=branch and s.doc_status='POSTED'
      and erp.has_permission('sales.view')
    union all
    select 'RETURN',r.id,r.label from linked_returns r where erp.has_permission('sales.view')
    union all
    select 'EXPENSE',e.id,e.label from linked_expenses e
    where erp.has_permission('finance.view') or erp.has_permission('finance.expenses')
      or erp.has_permission('accounting.view') or erp.has_permission('reports.view')
  ), currencies as (
    select c.id,c.code currency_code,c.decimal_places from public.currencies c
  )
  select jsonb_build_object(
    'session',session,
    'opening',coalesce((select jsonb_agg(to_jsonb(a)||(to_jsonb(c)-'id') order by a.currency_id)
      from opening a join currencies c on c.id=a.currency_id),'[]'::jsonb),
    'receipts',coalesce((select jsonb_agg(to_jsonb(a)||(to_jsonb(c)-'id') order by a.currency_id,a.method,a.account_id)
      from receipts a join currencies c on c.id=a.currency_id),'[]'::jsonb),
    'returns',coalesce((select jsonb_agg(to_jsonb(a)||(to_jsonb(c)-'id') order by a.currency_id,a.method,a.account_id)
      from refund_totals a join currencies c on c.id=a.currency_id),'[]'::jsonb),
    'expenses',coalesce((select jsonb_agg(to_jsonb(a)||(to_jsonb(c)-'id') order by a.currency_id,a.method,a.account_id)
      from expenses a join currencies c on c.id=a.currency_id),'[]'::jsonb),
    'reconciliations',coalesce((select jsonb_agg(to_jsonb(r)||(to_jsonb(c)-'id') order by r.count_date,r.id)
      from reconciliations r join currencies c on c.id=r.currency_id),'[]'::jsonb),
    'documents',coalesce((select jsonb_agg(to_jsonb(d) order by d.type,d.id) from documents d),'[]'::jsonb)
  ) into result;
  return result;
end $$;

revoke all on function erp.pos_history_rows() from public,anon,authenticated;
revoke all on function public.pos_shift_history(jsonb),
 public.pos_shift_history_options(text,text,integer),
 public.pos_shift_history_entry(bigint),public.pos_closed_shift_detail(bigint)
 from public,anon,authenticated;
grant execute on function public.pos_shift_history(jsonb),
 public.pos_shift_history_options(text,text,integer),
 public.pos_shift_history_entry(bigint),public.pos_closed_shift_detail(bigint)
 to authenticated;
commit;
