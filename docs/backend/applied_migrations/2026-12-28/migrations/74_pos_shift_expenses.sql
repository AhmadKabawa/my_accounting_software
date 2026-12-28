-- Requires the POS drawer financial movement attribution from migration 72.
begin;

create function erp.pos_own_expense_shift(p_session bigint, p_operate boolean)
returns public.pos_terminals
language plpgsql stable security definer set search_path to ''
as $$
declare terminal public.pos_terminals;
begin
  if auth.uid() is null or not erp.has_permission('finance.expenses')
     or not erp.has_permission('pos.session') then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','POS expense permission required');
  end if;

  select t.* into terminal
  from public.pos_sessions s join public.pos_terminals t on t.id=s.pos_terminal_id
  where s.id=p_session and s.cashier_user_id=auth.uid()
    and erp.can_access_branch(t.branch_id,p_operate);
  if not found then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Shift unavailable');
  end if;
  return terminal;
end $$;

create function public.pos_expense_context(p_session bigint) returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare
  terminal public.pos_terminals;
  eligible integer;
  base_eligible integer;
  selected_account record;
begin
  terminal:=erp.pos_own_expense_shift(p_session,true);
  if not terminal.is_active
     or not exists(select 1 from public.pos_sessions s where s.id=p_session and s.status='OPEN')
     or not exists(select 1 from public.user_pos_terminals u
       where u.pos_terminal_id=terminal.id and u.user_id=auth.uid()) then
    return jsonb_build_object('status','SHIFT_CHANGED');
  end if;

  -- There is currently no explicit expense account on the session or terminal.
  -- Prefer the sole eligible cash account, otherwise the sole base-currency account.
  select count(*),count(*) filter(where c.is_base)
  into eligible,base_eligible
  from erp.pos_tender_accounts(terminal.id) a
  join public.currencies c on c.id=a.currency_id
  where a.account_type='CASH';

  if eligible<>1 and base_eligible<>1 then
    return jsonb_build_object('status',
      case when eligible=0 then 'NO_CASH_ACCOUNT' else 'AMBIGUOUS_CASH_ACCOUNT' end);
  end if;

  select a.*,c.code,c.decimal_places into strict selected_account
  from erp.pos_tender_accounts(terminal.id) a
  join public.currencies c on c.id=a.currency_id
  where a.account_type='CASH' and (eligible=1 or c.is_base);
  return jsonb_build_object(
    'status','READY','session_id',p_session,'branch_id',terminal.branch_id,
    'branch_name',(select b.name from public.branches b where b.id=terminal.branch_id),
    'account_id',selected_account.account_id,'account_name',selected_account.account_name,
    'currency_id',selected_account.currency_id,'currency_code',selected_account.code,
    'decimal_places',selected_account.decimal_places
  );
end $$;

create function public.pos_post_expense(p_session bigint,p_expense_id bigint) returns jsonb
language plpgsql security definer set search_path to ''
as $$
declare
  terminal public.pos_terminals;
  expense public.expenses;
  context jsonb;
  posted_result jsonb;
begin
  terminal:=erp.pos_own_expense_shift(p_session,true);
  -- Finance posting locks the expense before inserting its drawer movement.
  select e.* into expense from public.expenses e
  where e.id=p_expense_id and e.created_by=auth.uid() and e.branch_id=terminal.branch_id
  for update;
  if not found then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','Expense unavailable');
  end if;

  if expense.status='POSTED' and expense.reversal_of_id is null
     and exists(select 1 from public.financial_transactions f
       where f.source_expense_id=expense.id and f.pos_session_id=p_session
         and f.financial_account_id=expense.financial_account_id and f.currency_id=expense.currency_id
         and f.transaction_type='EXPENSE' and f.direction='OUT' and f.amount=expense.amount) then
    return jsonb_build_object('expense_id',expense.id,'session_id',p_session,'status','POSTED');
  end if;
  if expense.status<>'DRAFT' or expense.reversal_of_id is not null then
    perform erp.raise_err('ERP22','INVALID_STATE','Expected an unposted expense','POS_EXPENSE_SHIFT_CHANGED');
  end if;

  -- The close RPC takes the same session row lock.
  if erp.pos_lock_open_ledger_session(p_session) is null then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift closed','POS_EXPENSE_SHIFT_CHANGED');
  end if;
  terminal:=erp.pos_require_session(p_session,false);
  context:=public.pos_expense_context(p_session);
  if context->>'status' is distinct from 'READY'
     or (context->>'branch_id')::bigint is distinct from expense.branch_id
     or (context->>'account_id')::bigint is distinct from expense.financial_account_id
     or (context->>'currency_id')::bigint is distinct from expense.currency_id then
    perform erp.raise_err('ERP22','INVALID_STATE','Shift expense context changed','POS_EXPENSE_SHIFT_CHANGED');
  end if;

  posted_result:=public.post_expense(expense.id);
  if not exists(select 1 from public.expenses e join public.financial_transactions f
    on f.source_expense_id=e.id where e.id=expense.id and e.status='POSTED'
      and f.pos_session_id=p_session and f.financial_account_id=expense.financial_account_id
      and f.currency_id=expense.currency_id and f.transaction_type='EXPENSE'
      and f.direction='OUT' and f.amount=e.amount) then
    perform erp.raise_err('ERP22','INVALID_STATE','Expense was not attributed to the shift','POS_EXPENSE_SHIFT_CHANGED');
  end if;
  return posted_result || jsonb_build_object('expense_id',expense.id,'session_id',p_session,'status','POSTED');
end $$;

create function public.pos_my_shift_expenses(
 p_session bigint,p_search text default '',p_sort text default 'date_desc',
 p_limit integer default 25,p_offset integer default 0
) returns jsonb
language plpgsql stable security definer set search_path to ''
as $$
declare terminal public.pos_terminals; result jsonb;
begin
  terminal:=erp.pos_own_expense_shift(p_session,false);
  if p_sort is null or p_sort not in ('date_asc','date_desc','reference_asc','reference_desc')
     or p_limit is null or p_limit not between 1 and 100 or p_offset is null or p_offset<0 then
    perform erp.raise_err('ERP22','INVALID_STATE','Invalid expense list query');
  end if;
  with scoped as (
    select e.id,e.reference_number as reference,k.name as category,e.expense_date,
      e.amount::text as amount,e.currency_id,c.code as currency_code,c.decimal_places,
      case when e.status='REVERSED' then 'REVERSED'
        when e.reviewed_at is not null then 'REVIEWED' else 'PENDING' end as review_status
    from public.financial_transactions f
    join public.expenses e on e.id=f.source_expense_id
    join public.expense_categories k on k.id=e.expense_category_id
    join public.currencies c on c.id=e.currency_id
    where f.pos_session_id=p_session and f.transaction_type='EXPENSE'
      and e.branch_id=terminal.branch_id and e.created_by=auth.uid()
      and e.reversal_of_id is null and e.status in ('POSTED','REVERSED')
  ), matched as (
    select * from scoped where coalesce(btrim(p_search),'')=''
      or strpos(lower(coalesce(reference,'')),lower(btrim(p_search)))>0
      or strpos(lower(category),lower(btrim(p_search)))>0
  ), ranked as (
    select matched.*,row_number() over (order by
      case when p_sort='date_desc' then expense_date end desc,
      case when p_sort='date_asc' then expense_date end,
      case when p_sort='reference_desc' then lower(reference) end desc nulls last,
      case when p_sort='reference_asc' then lower(reference) end nulls last,
      id desc) as rn
    from matched
  )
  select jsonb_build_object(
    'total_count',(select count(*) from matched),
    'unreviewed_count',(select count(*) from matched where review_status='PENDING'),
    'rows',coalesce(jsonb_agg(to_jsonb(ranked)-'rn' order by rn),'[]'::jsonb)
  ) into result from ranked where rn>p_offset and rn<=p_offset::bigint+p_limit;
  return result;
end $$;

revoke all on function erp.pos_own_expense_shift(bigint,boolean) from public,anon,authenticated;
revoke all on function public.pos_expense_context(bigint),
 public.pos_post_expense(bigint,bigint),public.pos_my_shift_expenses(bigint,text,text,integer,integer)
 from public,anon,authenticated;
grant execute on function public.pos_expense_context(bigint),
 public.pos_post_expense(bigint,bigint),public.pos_my_shift_expenses(bigint,text,text,integer,integer)
 to authenticated;
commit;
