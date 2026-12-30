begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if not exists (
    select 1 from pg_catalog.pg_proc p
    join pg_catalog.pg_roles r on r.oid=p.proowner
    join pg_catalog.pg_trigger t on t.tgfoid=p.oid
    where p.oid=to_regprocedure('erp.pos_ledger_lock_v57()')
      and p.prosecdef and r.rolname='postgres'
      and p.proconfig=array['search_path=""']
      and p.proacl::text='{postgres=X/postgres,service_role=X/postgres}'
      and pg_catalog.pg_get_triggerdef(t.oid)=$binding$CREATE TRIGGER trg_pos_ledger_lock_v57 BEFORE INSERT ON public.financial_transactions FOR EACH ROW EXECUTE FUNCTION erp.pos_ledger_lock_v57()$binding$
      and p.prosrc=$source$
declare
  v_branch bigint;
  v_original bigint;
  v_original_shift bigint;
begin
  -- Existing explicit POS flows have already validated the session and scope.
  -- Keep rejecting an explicitly linked movement if its session closes first.
  if new.pos_session_id is not null then
    if erp.pos_lock_open_ledger_session(new.pos_session_id) is null then
      perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
    end if;
    return new;
  end if;

  if auth.uid() is null or not exists (
    select 1 from public.financial_accounts a where a.id=new.financial_account_id and a.type='CASH'
  ) then
    return new;
  end if;

  if new.transaction_type='EXPENSE' and new.source_expense_id is not null then
    select e.branch_id,e.reversal_of_id into strict v_branch,v_original
    from public.expenses e where e.id=new.source_expense_id;
    if v_original is not null then
      select f.pos_session_id into v_original_shift from public.financial_transactions f
      where f.source_expense_id=v_original and f.financial_account_id=new.financial_account_id;
    end if;
  elsif new.transaction_type='TRANSFER' and new.source_money_transfer_id is not null then
    -- A transfer has account-level branch scope. Tenders below match the exact
    -- cashbox of the terminal, including when a cash account has no direct branch.
    select t.reversal_of_id into strict v_original
    from public.money_transfers t where t.id=new.source_money_transfer_id;
    if v_original is not null then
      select f.pos_session_id into v_original_shift from public.financial_transactions f
      where f.source_money_transfer_id=v_original and f.financial_account_id=new.financial_account_id
        and f.direction<>new.direction;
    end if;
  elsif new.transaction_type='PAYMENT' and new.source_payment_line_id is not null then
    -- Refunds and other special document flows keep their explicit behavior.
    -- reverse_payment resolves the exact original line before inserting its inverse.
    select p.branch_id into v_branch
    from public.payments p join public.payment_lines l on l.payment_id=p.id
    where l.id=new.source_payment_line_id and p.reversal_of_payment_id is null
      and p.payment_type in ('CUSTOMER_RECEIPT','SUPPLIER_PAYMENT','EMPLOYEE_PAYMENT')
      and p.payment_context<>'SALE_RECEIPT';
    if not found then return new; end if;
  else
    return new;
  end if;

  if v_original is not null then
    new.pos_session_id := erp.pos_lock_open_ledger_session(v_original_shift);
    return new;
  end if;

  select s.id into new.pos_session_id
  from public.pos_sessions s join public.pos_terminals t on t.id=s.pos_terminal_id
  where s.cashier_user_id=auth.uid() and s.status='OPEN' and t.is_active
    and (v_branch is null or v_branch=t.branch_id)
    and erp.can_access_branch(t.branch_id,true)
    and exists (
      select 1 from erp.pos_tender_accounts(t.id) a
      where a.account_id=new.financial_account_id and a.account_type='CASH'
    )
  for update of s;
  return new;
end $source$
  ) then raise exception '123 baseline POS ledger function or trigger changed'; end if;
  if not exists (
    select 1 from pg_catalog.pg_index i
    where i.indexrelid=to_regclass('public.ux_pos_sessions_one_open_per_cashier')
      and i.indisvalid and i.indisunique
      and pg_catalog.pg_get_indexdef(i.indexrelid)=$unique$CREATE UNIQUE INDEX ux_pos_sessions_one_open_per_cashier ON public.pos_sessions USING btree (cashier_user_id) WHERE ((status)::text = 'OPEN'::text)$unique$
  ) then raise exception '123 open shift uniqueness baseline changed'; end if;
end $guard$;
CREATE OR REPLACE FUNCTION erp.pos_ledger_lock_v57()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_branch bigint;
  v_original bigint;
  v_original_shift bigint;
  v_require_drawer boolean := false;
begin
  -- Existing explicit POS flows have already validated the session and scope.
  -- Keep rejecting an explicitly linked movement if its session closes first.
  if new.pos_session_id is not null then
    if erp.pos_lock_open_ledger_session(new.pos_session_id) is null then
      perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
    end if;
    return new;
  end if;

  if auth.uid() is null or not exists (
    select 1 from public.financial_accounts a where a.id=new.financial_account_id and a.type='CASH'
  ) then
    return new;
  end if;

  if new.transaction_type='EXPENSE' and new.source_expense_id is not null then
    select e.branch_id,e.reversal_of_id into strict v_branch,v_original
    from public.expenses e where e.id=new.source_expense_id;
    if v_original is not null then
      select f.pos_session_id into v_original_shift from public.financial_transactions f
      where f.source_expense_id=v_original and f.financial_account_id=new.financial_account_id;
    end if;
  elsif new.transaction_type='TRANSFER' and new.source_money_transfer_id is not null then
    -- A transfer has account-level branch scope. Tenders below match the exact
    -- cashbox of the terminal, including when a cash account has no direct branch.
    v_require_drawer := true;
    select t.reversal_of_id into strict v_original
    from public.money_transfers t where t.id=new.source_money_transfer_id;
    if v_original is not null then
      select f.pos_session_id into v_original_shift from public.financial_transactions f
      where f.source_money_transfer_id=v_original and f.financial_account_id=new.financial_account_id
        and f.direction<>new.direction;
    end if;
  elsif new.transaction_type='PAYMENT' and new.source_payment_line_id is not null then
    -- Refunds and other special document flows keep their explicit behavior.
    -- reverse_payment resolves the exact original line before inserting its inverse.
    select p.branch_id,p.payment_type in ('OWNER_CONTRIBUTION','OWNER_WITHDRAWAL')
      into v_branch,v_require_drawer
    from public.payments p join public.payment_lines l on l.payment_id=p.id
    where l.id=new.source_payment_line_id and p.reversal_of_payment_id is null
      and (p.payment_type in ('OWNER_CONTRIBUTION','OWNER_WITHDRAWAL')
        or (p.payment_type in ('CUSTOMER_RECEIPT','SUPPLIER_PAYMENT','EMPLOYEE_PAYMENT')
          and p.payment_context<>'SALE_RECEIPT'));
    if not found then return new; end if;
  else
    return new;
  end if;

  if v_original is not null then
    new.pos_session_id := erp.pos_lock_open_ledger_session(v_original_shift);
    return new;
  end if;

  select s.id into new.pos_session_id
  from public.pos_sessions s join public.pos_terminals t on t.id=s.pos_terminal_id
  where s.cashier_user_id=auth.uid() and s.status='OPEN' and t.is_active
    and (v_branch is null or v_branch=t.branch_id)
    and erp.can_access_branch(t.branch_id,true)
    and exists (
      select 1 from erp.pos_tender_accounts(t.id) a
      where a.account_id=new.financial_account_id and a.account_type='CASH'
    )
  for update of s;

  if v_require_drawer and new.pos_session_id is null and exists (
    select 1 from public.pos_terminals t
    cross join lateral erp.pos_tender_accounts(t.id) a
    where t.is_active and a.account_id=new.financial_account_id and a.account_type='CASH'
  ) then
    perform erp.raise_err('ERP22','INVALID_STATE','يلزم فتح وردية لدرج النقد المحدد','POS_DRAWER_SESSION_REQUIRED');
  end if;
  return new;
end $function$;
commit;
