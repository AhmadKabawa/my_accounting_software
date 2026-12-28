-- Restore the pre-migration functions and remove the private count snapshot.
-- Already posted movements remain part of the immutable financial ledger.
begin;

set local lock_timeout = '4s';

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
  if plan is distinct from previous.review then
    perform erp.raise_err('ERP22','INVALID_STATE','Count or expected amount changed; record a recount');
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
  insert into erp.pos_count_attempts(attempt_uuid,session_id,actor_id,recount_reason,counts,review)
    values(p_attempt,p_session,auth.uid(),reason,p_counts,plan);
  return plan;
end $function$;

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

  select pay.pos_session_id where exists (select 1 from public.pos_sessions s where s.id = pay.pos_session_id and s.status = 'OPEN') into v_session;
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
            v_session, v_new_line, 'PAYMENT', np.id, now(), v_note);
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

CREATE OR REPLACE FUNCTION erp.pos_ledger_lock_v57()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s public.pos_sessions;
begin
  if new.pos_session_id is not null then
    select * into s from public.pos_sessions where id=new.pos_session_id for update;
    if s.id is null or s.status<>'OPEN' then
      perform erp.raise_err('ERP22','INVALID_STATE','الوردية غير مفتوحة');
    end if;
  end if;
  return new;
end $function$;

drop function erp.pos_cash_movement_count(bigint);
drop function erp.pos_lock_open_ledger_session(bigint);
alter table erp.pos_count_attempts drop column cash_movement_count;

commit;
