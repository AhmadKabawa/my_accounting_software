-- Attribute finance cash movements at ledger insertion, in the posting transaction.
-- Existing ledger rows are immutable. Old open count attempts require one fresh count.
begin;

set local lock_timeout = '4s';

alter table erp.pos_count_attempts add column cash_movement_count bigint;

-- Shared by explicit payment reversals and drawer-source reversals. The row
-- lock serializes the decision with count and close, including a concurrent close.
create function erp.pos_lock_open_ledger_session(p_session bigint)
returns bigint language sql volatile strict security definer set search_path to ''
as $$
  select s.id from public.pos_sessions s
  where s.id=p_session and s.status='OPEN' for update
$$;

-- An append-only ledger lets the count detect intervening offsetting movements
-- even when the expected amount returns to the same value.
create function erp.pos_cash_movement_count(p_session bigint)
returns bigint language sql stable strict security definer set search_path to ''
as $$
  select count(*) from public.financial_transactions f
  join public.financial_accounts a on a.id=f.financial_account_id and a.type='CASH'
  where f.pos_session_id=p_session
$$;

revoke all on function erp.pos_lock_open_ledger_session(bigint) from public, anon, authenticated;
revoke all on function erp.pos_cash_movement_count(bigint) from public, anon, authenticated;

create or replace function erp.pos_ledger_lock_v57() returns trigger
language plpgsql security definer set search_path to ''
as $$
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
end $$;

CREATE OR REPLACE FUNCTION public.reverse_payment(p_payment_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  pay public.payments; np public.payments; ln record; lg record; v_rem record;
  v_map jsonb := '{}'::jsonb; v_new_line bigint; v_session bigint; v_oj bigint; v_rj bigint; v_note text;
begin
  select * into pay from public.payments where id = p_payment_id for update;
  if pay.id is null then perform erp.raise_err('ERP22','INVALID_STATE','الدفعة غير موجودة'); end if;
  perform erp.require_perm(array['payment.cancel']);
  perform erp.require_branch(pay.branch_id);
  if pay.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا تُعكس إلا دفعة مُرحَّلة (حالتها %s)', pay.status));
  end if;
  if pay.reversal_of_payment_id is not null then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس');
  end if;
  if exists (select 1 from public.payments x where x.reversal_of_payment_id = pay.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','الدفعة معكوسة مسبقاً');
  end if;
  -- سلفة منشأة بهذه الدفعة ومستعملة في دفعات مُرحَّلة: اعكس التطبيقات أولاً
  if exists (
    select 1 from public.payment_allocations c join public.payments cp on cp.id = c.payment_id
     where c.allocation_type = 'ADVANCE_APPLICATION' and cp.status = 'POSTED'
       and c.parent_allocation_id in (select a.id from public.payment_allocations a where a.payment_id = pay.id and a.allocation_type = 'ADVANCE')) then
    perform erp.raise_err('ERP22','INVALID_STATE','سلفة هذه الدفعة مستعملة في دفعات مُرحَّلة؛ اعكس التطبيقات أولاً');
  end if;
  -- دفعة استرداد يعتمد عليها مرتجع مُرحَّل
  if exists (select 1 from public.sales_returns r where r.refund_payment_id = pay.id and r.status = 'POSTED')
     or exists (select 1 from public.purchase_returns r where r.refund_payment_id = pay.id and r.status = 'POSTED') then
    perform erp.raise_err('ERP22','INVALID_STATE','هذه الدفعة هي استرداد لمرتجع مُرحَّل ولا تُعكس منفردة');
  end if;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'PAYMENT' and j.source_id = pay.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذه الدفعة'); end if;
  perform erp.assert_period_open(erp.local_date());

  v_session := erp.pos_lock_open_ledger_session(pay.pos_session_id);
  v_note := 'عكس الدفعة #' || pay.id || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  perform erp.sys_begin();

  insert into public.payments (party_id, branch_id, pos_session_id, payment_type, payment_context, reason_id, status,
                               payment_date, reversal_of_payment_id, notes)
  values (pay.party_id, pay.branch_id, v_session, pay.payment_type, pay.payment_context, pay.reason_id, 'POSTED',
          now(), pay.id, v_note)
  returning * into np;

  -- أسطر معاكسة + حركات مالية معاكسة
  for ln in select * from public.payment_lines where payment_id = pay.id order by id loop
    insert into public.payment_lines (payment_id, financial_account_id, currency_id, amount, direction, line_type,
                                      parent_line_id, payment_method, exchange_rate, notes)
    values (np.id, ln.financial_account_id, ln.currency_id, ln.amount,
            case ln.direction when 'IN' then 'OUT' else 'IN' end, ln.line_type,
            (v_map ->> ln.parent_line_id::text)::bigint, ln.payment_method, ln.exchange_rate, 'عكس السطر #' || ln.id)
    returning id into v_new_line;
    v_map := v_map || jsonb_build_object(ln.id::text, v_new_line);
    insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id, pos_session_id,
                                               source_payment_line_id, reference_type, reference_id, transaction_date, notes)
    values (ln.financial_account_id, 'PAYMENT', case ln.direction when 'IN' then 'OUT' else 'IN' end, ln.amount, ln.currency_id,
            coalesce(v_session, erp.pos_lock_open_ledger_session((
              select f.pos_session_id from public.financial_transactions f
              where f.source_payment_line_id = ln.id
            ))), v_new_line, 'PAYMENT', np.id, now(), v_note);
  end loop;

  -- سجل الطرف: قيود معاكسة
  for lg in select * from public.party_ledger_entries where source_type = 'PAYMENT' and source_id = pay.id order by id loop
    perform erp.ledger_add(lg.party_id, lg.currency_id, lg.entry_type, lg.credit, lg.debit, 'PAYMENT', np.id, now());
  end loop;

  -- القيد
  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس دفعة #' || pay.id);

  update public.payments set status = 'REVERSED' where id = pay.id;

  for v_rem in
    select 'SALE' as k, a.sale_id as id from public.payment_allocations a where a.payment_id = pay.id and a.sale_id is not null
    union select 'PURCHASE', a.purchase_invoice_id from public.payment_allocations a where a.payment_id = pay.id and a.purchase_invoice_id is not null
    union select 'SALE', r.sale_id from public.payment_allocations a join public.sales_returns r on r.id = a.sales_return_id where a.payment_id = pay.id
    union select 'PURCHASE', r.purchase_invoice_id from public.payment_allocations a join public.purchase_returns r on r.id = a.purchase_return_id where a.payment_id = pay.id
  loop
    perform erp.refresh_payment_status(v_rem.k, v_rem.id);
  end loop;

  return jsonb_build_object('payment_id', pay.id, 'reversal_payment_id', np.id, 'reversal_journal_id', v_rj);
end $function$;

CREATE OR REPLACE FUNCTION public.pos_expected_cash(p_session bigint, p_counts jsonb, p_attempt uuid, p_recount_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.pos_terminals; previous erp.pos_count_attempts; plan jsonb;
  reason text:=nullif(btrim(p_recount_reason),'');
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  if p_attempt is null then perform erp.raise_err('ERP22','INVALID_STATE','Count attempt UUID required'); end if;
  select * into previous from erp.pos_count_attempts where attempt_uuid=p_attempt;
  if previous.id is not null then
    if previous.session_id<>p_session or previous.actor_id is distinct from auth.uid()
       or previous.counts is distinct from p_counts or previous.recount_reason is distinct from reason then
      perform erp.raise_err('ERP22','INVALID_STATE','Count attempt UUID already used');
    end if;
    return previous.review;
  end if;
  if reason is null and exists(select 1 from erp.pos_count_attempts where session_id=p_session) then
    perform erp.raise_err('ERP22','INVALID_STATE','Recount reason required');
  end if;
  plan:=erp.pos_cash_count_plan(p_session,t.id,p_counts);
  insert into erp.pos_count_attempts(
    attempt_uuid,session_id,actor_id,recount_reason,counts,review,cash_movement_count)
  values(p_attempt,p_session,auth.uid(),reason,p_counts,plan,erp.pos_cash_movement_count(p_session));
  return plan;
end $function$;

CREATE OR REPLACE FUNCTION public.pos_close_shift(p_session bigint, p_counts jsonb, p_attempt uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t public.pos_terminals; plan jsonb; a jsonb; j jsonb; rid bigint; reason text;
  previous erp.pos_count_attempts;
begin
  perform erp.require_perm(array['reconcile.cash']);
  t:=erp.pos_require_session(p_session,true);
  select * into previous from erp.pos_count_attempts where session_id=p_session order by id desc limit 1;
  if previous.id is null or previous.attempt_uuid is distinct from p_attempt
     or previous.actor_id is distinct from auth.uid() then
    perform erp.raise_err('ERP22','INVALID_STATE','Latest recorded count required');
  end if;
  plan:=erp.pos_cash_count_plan(p_session,t.id,p_counts);
  if plan is distinct from previous.review
     or previous.cash_movement_count is distinct from erp.pos_cash_movement_count(p_session) then
    perform erp.raise_err('ERP22','INVALID_STATE','Cash changed; record a recount', 'POS_RECOUNT_REQUIRED');
  end if;
  perform set_config('erp.pos_close_v57',p_session::text,true);
  -- Recalculate under session row lock. Client expected is only a compare-and-
  -- confirm token; never used as the persisted amount.
  for a in select value from jsonb_array_elements(plan) loop
    select value into j from jsonb_array_elements(p_counts)
      where value->>'currency_id'=a->>'currency_id';
    if (j->>'expected_amount')::numeric is distinct from (a->>'expected_amount')::numeric then
      perform erp.raise_err('ERP22','INVALID_STATE','Expected cash changed; review again');
    end if;
    reason:=nullif(btrim(j->>'reason'),'');
    if (a->>'difference')::numeric<>0 and reason is null then
      perform erp.raise_err('ERP22','INVALID_STATE','سبب الفرق مطلوب');
    end if;
    if exists(select 1 from public.cash_reconciliations r where r.pos_session_id=p_session
       and r.financial_account_id=(a->>'account_id')::bigint and r.status in ('DRAFT','POSTED') and r.reversal_of_id is null) then
      perform erp.raise_err('ERP22','INVALID_STATE','Existing reconciliation must be resolved first');
    end if;
    insert into public.cash_reconciliations(financial_account_id,pos_session_id,count_date,
      expected_amount,counted_amount,difference_amount,reason)
    values((a->>'account_id')::bigint,p_session,now(),(a->>'expected_amount')::numeric,
      (a->>'counted_amount')::numeric,(a->>'difference')::numeric,reason) returning id into rid;
    perform public.post_cash_reconciliation(rid);
    perform set_config('erp.system_post','off',true);
  end loop;
  perform set_config('erp.pos_close_v57',p_session::text,true);
  update public.pos_sessions set status='CLOSED',closed_at=now(),closed_by=auth.uid() where id=p_session;
  perform set_config('erp.pos_close_v57','',true);
  return jsonb_build_object('session_id',p_session,'status','CLOSED','counts',plan);
end $function$;

commit;
