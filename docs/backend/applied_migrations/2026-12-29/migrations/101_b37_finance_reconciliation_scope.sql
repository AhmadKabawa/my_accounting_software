-- B-37: finance transfer, balance and cash reconciliation permission/scope.
do $baseline$ begin
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_balance_adjustment(bigint)'::regprocedure)='79600a44f95dbbe9052a78b575289d81', 'Unexpected baseline: post_balance_adjustment(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_balance_adjustment(bigint,text)'::regprocedure)='4e98e94cb2d25f809e8f79c2b8f2d691', 'Unexpected baseline: reverse_balance_adjustment(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_money_transfer(bigint)'::regprocedure)='e78ce3d5f5b48e7e05cb0bfb6651c67e', 'Unexpected baseline: post_money_transfer(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_money_transfer(bigint,text)'::regprocedure)='f60263b82b9e91796f3b7667f620f27b', 'Unexpected baseline: reverse_money_transfer(bigint,text)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.post_cash_reconciliation(bigint)'::regprocedure)='fdac7c13ed0d9a87f27814e19ae66c60', 'Unexpected baseline: post_cash_reconciliation(bigint)';
  assert (select md5(replace(prosrc,chr(13),'')) from pg_proc where oid='public.reverse_cash_reconciliation(bigint,text)'::regprocedure)='4fcae1ffe60856a5f8ac2d8c28d53aec', 'Unexpected baseline: reverse_cash_reconciliation(bigint,text)';
end $baseline$;
CREATE OR REPLACE FUNCTION public.post_balance_adjustment(p_adjustment_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  b public.balance_adjustments; rs public.payment_reasons;
  v_is_c boolean; v_is_s boolean; v_acct bigint; v_rate numeric; v_base_amt numeric; v_debit boolean; v_jid bigint;
begin
  perform erp.require_perm(array['balance.adjust']);
  select * into b from public.balance_adjustments where id = p_adjustment_id for update;
  if b.id is null then perform erp.raise_err('ERP22','INVALID_STATE','تسوية الرصيد غير موجودة'); end if;
  if b.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل تسوية حالتها %s', b.status));
  end if;

  select * into rs from public.payment_reasons where id = b.reason_id;
  if rs.id is null or not rs.is_active or rs.applies_to is distinct from 'ADJUSTMENT' or rs.gl_account_id is null then
    perform erp.raise_err('ERP17','REASON_MISMATCH','سبب التسوية غير فعّال أو غير مرتبط بحساب محاسبي');
  end if;
  select exists (select 1 from public.customers c where c.party_id = b.party_id) into v_is_c;
  select exists (select 1 from public.suppliers s where s.party_id = b.party_id) into v_is_s;
  if v_is_c and v_is_s then
    perform erp.raise_err('ERP22','INVALID_STATE','الطرف زبون ومورد معاً: تعذّر تحديد حساب الذمة', 'party_id=' || b.party_id);
  elsif v_is_c then v_acct := erp.gl('AR_CUSTOMERS');
  elsif v_is_s then v_acct := erp.gl('AP_SUPPLIERS');
  else
    perform erp.raise_err('ERP22','INVALID_STATE','تسوية الرصيد تخص الزبائن والموردين فقط', 'party_id=' || b.party_id);
  end if;
  perform erp.assert_period_open(erp.local_date(b.adjustment_date));

  v_rate := erp.resolve_rate(b.currency_id, null, b.adjustment_date);
  v_base_amt := round(b.amount * v_rate, 4);
  v_debit := b.side = 'DEBIT';
  perform erp.sys_begin();

  -- الأثر 1: سجل الطرف
  perform erp.ledger_add(b.party_id, b.currency_id, 'ADJUSTMENT',
                         case when v_debit then b.amount else 0 end,
                         case when v_debit then 0 else b.amount end,
                         'BALANCE_ADJ', b.id, b.adjustment_date);

  -- الأثر 2: القيد (الجهة المدينة في سجل الطرف = مدين على حساب الذمة)
  v_jid := erp.post_journal(erp.local_date(b.adjustment_date), null, 'تسوية رصيد #' || b.adjustment_number, 'BALANCE_ADJ', b.id,
    jsonb_build_array(
      erp.jl_line(v_acct, b.party_id, b.currency_id, v_rate, b.amount, not v_debit, v_base_amt, rs.name, true),
      erp.jl_line(rs.gl_account_id, null, b.currency_id, v_rate, b.amount, v_debit, v_base_amt, rs.name)));

  update public.balance_adjustments set status = 'POSTED', posted_at = now() where id = b.id;
  return jsonb_build_object('adjustment_id', b.id, 'side', b.side, 'amount', b.amount, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.reverse_balance_adjustment(p_adjustment_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b public.balance_adjustments; nb public.balance_adjustments; v_oj bigint; v_rj bigint; v_note text; v_debit boolean;
begin
  perform erp.require_perm(array['accounting.post']);
  select * into b from public.balance_adjustments where id = p_adjustment_id for update;
  if b.id is null then perform erp.raise_err('ERP22','INVALID_STATE','تسوية الرصيد غير موجودة'); end if;
  if b.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا تُعكس إلا تسوية مُرحَّلة (حالتها %s)', b.status));
  end if;
  if b.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس'); end if;
  if exists (select 1 from public.balance_adjustments x where x.reversal_of_id = b.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','التسوية معكوسة مسبقاً');
  end if;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'BALANCE_ADJ' and j.source_id = b.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذه التسوية'); end if;
  perform erp.assert_period_open(erp.local_date());

  v_note := 'عكس التسوية ' || b.adjustment_number || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  v_debit := b.side = 'CREDIT';   -- الجهة المعاكسة
  perform erp.sys_begin();
  insert into public.balance_adjustments (party_id, currency_id, side, amount, reason_id, adjustment_date, status, reversal_of_id, posted_at, notes)
  values (b.party_id, b.currency_id, case b.side when 'DEBIT' then 'CREDIT' else 'DEBIT' end, b.amount, b.reason_id,
          now(), 'POSTED', b.id, now(), v_note)
  returning * into nb;
  perform erp.ledger_add(b.party_id, b.currency_id, 'ADJUSTMENT',
                         case when v_debit then b.amount else 0 end, case when v_debit then 0 else b.amount end,
                         'BALANCE_ADJ', nb.id, now());
  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس تسوية رصيد ' || b.adjustment_number);
  update public.balance_adjustments set status = 'REVERSED' where id = b.id;
  return jsonb_build_object('adjustment_id', b.id, 'reversal_adjustment_id', nb.id, 'reversal_journal_id', v_rj);
end $function$;

CREATE OR REPLACE FUNCTION public.post_money_transfer(p_transfer_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 t public.money_transfers; fa_from public.financial_accounts; fa_to public.financial_accounts;
 v_base bigint:=erp.base_currency_id(); v_rate_from numeric; v_rate_to numeric;
 v_base_from numeric; v_base_to numeric; v_diff numeric; v_lines jsonb; v_jid bigint; v_branch bigint;
begin
  perform erp.require_perm(array['finance.manage']);
  select d.* into t from public.money_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or (
      exists(select 1 from public.financial_accounts f where f.id=d.from_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true)))
      and exists(select 1 from public.financial_accounts f where f.id=d.to_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true))))) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Money transfer unavailable in operating scope'); end if;
 if t.status<>'DRAFT' then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION',format('لا يمكن ترحيل تحويل مالي حالته %s',t.status)); end if;
 select * into fa_from from public.financial_accounts where id=t.from_account_id;
 select * into fa_to from public.financial_accounts where id=t.to_account_id;
 if fa_from.id is null or fa_to.id is null or not fa_from.is_active or not fa_to.is_active then
   perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','أحد الحسابين المالّيين غير موجود أو غير فعّال');
 end if;
 if fa_from.gl_account_id is null or fa_to.gl_account_id is null then
   perform erp.raise_err('ERP22','INVALID_STATE','أحد الحسابين الماليين غير مرتبط بحساب محاسبي');
 end if;
 if fa_from.branch_id is not null then perform erp.require_branch(fa_from.branch_id); end if;
 if fa_to.branch_id is not null then perform erp.require_branch(fa_to.branch_id); end if;
 v_branch:=coalesce(fa_from.branch_id,fa_to.branch_id);
 if t.from_amount<=0 or t.to_amount<=0 then perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','مبلغا التحويل يجب أن يكونا أكبر من صفر'); end if;
 if fa_from.currency_id<>fa_to.currency_id then
   if t.exchange_rate is null or t.exchange_rate<=0
      or round(t.exchange_rate,8)<>round(t.to_amount/t.from_amount,8) then
     perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','سعر الصرف المشتق لا يطابق نسبة المبلغين المدخلين',
       format('from=%s;to=%s;rate=%s;derived=%s',t.from_amount,t.to_amount,t.exchange_rate,t.to_amount/t.from_amount));
   end if;
 elsif t.from_amount<>t.to_amount then
   perform erp.raise_err('ERP15','TRANSFER_RATE_INVALID','الحسابان بنفس العملة: يجب تساوي المبلغين');
 end if;
 perform erp.assert_period_open(erp.local_date(t.transfer_date));
 v_rate_from:=erp.resolve_rate(fa_from.currency_id,null,t.transfer_date);
 v_rate_to:=erp.resolve_rate(fa_to.currency_id,null,t.transfer_date);
 v_base_from:=round(t.from_amount*v_rate_from,4);
 v_base_to:=round(t.to_amount*v_rate_to,4);
 v_diff:=v_base_to-v_base_from;
 perform erp.sys_begin();
 insert into public.financial_transactions(financial_account_id,transaction_type,direction,amount,currency_id,
   source_money_transfer_id,reference_type,reference_id,transaction_date,notes)
 values
   (fa_from.id,'TRANSFER','OUT',t.from_amount,fa_from.currency_id,t.id,'MONEY_TRANSFER',t.id,t.transfer_date,t.notes),
   (fa_to.id,'TRANSFER','IN',t.to_amount,fa_to.currency_id,t.id,'MONEY_TRANSFER',t.id,t.transfer_date,t.notes);
 v_lines:=jsonb_build_array(
   erp.jl_line(fa_to.gl_account_id,null,fa_to.currency_id,v_rate_to,t.to_amount,false,v_base_to,'تحويل وارد'),
   erp.jl_line(fa_from.gl_account_id,null,fa_from.currency_id,v_rate_from,t.from_amount,true,v_base_from,'تحويل صادر'));
 if v_diff>0 then
   v_lines:=v_lines||erp.jl_line(erp.gl('FX_GAIN',v_branch),null,v_base,1,v_diff,true,v_diff,'أرباح فروق العملة');
 elsif v_diff<0 then
   v_lines:=v_lines||erp.jl_line(erp.gl('FX_LOSS',v_branch),null,v_base,1,-v_diff,false,-v_diff,'خسائر فروق العملة');
 end if;
 v_jid:=erp.post_journal(erp.local_date(t.transfer_date),v_branch,'تحويل مالي #'||t.id,'MONEY_TRANSFER',t.id,v_lines);
 update public.money_transfers set status='POSTED' where id=t.id;
 return jsonb_build_object('transfer_id',t.id,'from_amount',t.from_amount,'to_amount',t.to_amount,
   'fx_difference_base',round(v_diff,4),'journal_id',v_jid);
end
$function$;

CREATE OR REPLACE FUNCTION public.reverse_money_transfer(p_transfer_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  t public.money_transfers; nt public.money_transfers; fa_from public.financial_accounts; fa_to public.financial_accounts;
  v_oj bigint; v_rj bigint; v_note text; v_rate numeric;
begin
  perform erp.require_perm(array['accounting.post']);
  select d.* into t from public.money_transfers d where d.id=p_transfer_id
    and ((auth.uid() is null and erp.is_service_context()) or (
      exists(select 1 from public.financial_accounts f where f.id=d.from_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true)))
      and exists(select 1 from public.financial_accounts f where f.id=d.to_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true))))) for update;
  if t.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Money transfer unavailable in operating scope'); end if;
  select * into fa_from from public.financial_accounts where id = t.from_account_id;
  select * into fa_to   from public.financial_accounts where id = t.to_account_id;
  if fa_from.branch_id is not null then perform erp.require_branch(fa_from.branch_id); end if;
  if fa_to.branch_id   is not null then perform erp.require_branch(fa_to.branch_id);   end if;
  if t.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُعكس إلا تحويل مُرحَّل (حالته %s)', t.status));
  end if;
  if t.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس'); end if;
  if exists (select 1 from public.money_transfers x where x.reversal_of_id = t.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','التحويل معكوس مسبقاً');
  end if;
  select j.id into v_oj from public.journal_entries j
   where j.source_type = 'MONEY_TRANSFER' and j.source_id = t.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
  if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذا التحويل'); end if;
  perform erp.assert_period_open(erp.local_date());

  v_note := 'عكس التحويل المالي #' || t.id || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  v_rate := case when fa_from.currency_id = fa_to.currency_id then t.exchange_rate else t.from_amount / t.to_amount end;
  perform erp.sys_begin();
  insert into public.money_transfers (from_account_id, to_account_id, from_amount, to_amount, exchange_rate, transfer_date, status,
                                      reason_type, reason_id, related_party_id, notes, reversal_of_id)
  values (t.to_account_id, t.from_account_id, t.to_amount, t.from_amount, v_rate, now(), 'POSTED',
          t.reason_type, t.reason_id, t.related_party_id, v_note, t.id)
  returning * into nt;
  insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id,
                                             source_money_transfer_id, reference_type, reference_id, transaction_date, notes)
  values (fa_to.id,   'TRANSFER', 'OUT', t.to_amount,   fa_to.currency_id,   nt.id, 'MONEY_TRANSFER', nt.id, now(), v_note),
         (fa_from.id, 'TRANSFER', 'IN',  t.from_amount, fa_from.currency_id, nt.id, 'MONEY_TRANSFER', nt.id, now(), v_note);
  v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس تحويل مالي #' || t.id);
  update public.money_transfers set status = 'REVERSED' where id = t.id;
  return jsonb_build_object('transfer_id', t.id, 'reversal_transfer_id', nt.id, 'reversal_journal_id', v_rj);
end $function$;

CREATE OR REPLACE FUNCTION public.post_cash_reconciliation(p_recon_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  r public.cash_reconciliations; fa public.financial_accounts;
  v_diff numeric; v_rate numeric; v_base_amt numeric; v_jid bigint; v_lines jsonb;
begin
  perform erp.require_perm(array['reconcile.cash','pos.session']);
  select d.* into r from public.cash_reconciliations d where d.id=p_recon_id
    and ((auth.uid() is null and erp.is_service_context()) or (
      exists(select 1 from public.financial_accounts f where f.id=d.financial_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true)))
      and ((d.pos_session_id is null and erp.has_permission('reconcile.cash')) or exists (
        select 1 from public.pos_sessions s join public.pos_terminals t on t.id=s.pos_terminal_id
        where s.id=d.pos_session_id and erp.can_access_branch(t.branch_id,true)
          and (s.cashier_user_id=auth.uid() or erp.has_permission('pos.manage'))
          and not erp.pos_hide_uncounted(s.id))))) for update;
  if r.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Cash reconciliation unavailable in operating scope'); end if;
  select * into fa from public.financial_accounts where id = r.financial_account_id;
  if fa.id is null or not fa.is_active then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','الحساب المالي غير موجود أو غير فعّال');
  end if;
  if fa.type is distinct from 'CASH' then
    perform erp.raise_err('ERP20','ACCOUNT_TYPE_INVALID','جرد الصندوق يتطلب حساباً مالياً من نوع CASH');
  end if;
  if fa.gl_account_id is null then
    perform erp.raise_err('ERP22','INVALID_STATE','الحساب المالي غير مرتبط بحساب محاسبي');
  end if;
  if fa.branch_id is not null then perform erp.require_branch(fa.branch_id); end if;
  if r.status <> 'DRAFT' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يمكن ترحيل جرد نقدي حالته %s', r.status));
  end if;
  perform erp.assert_session_open(r.pos_session_id);
  perform erp.assert_period_open(erp.local_date(r.count_date));

  v_diff := r.counted_amount - r.expected_amount;
  perform erp.sys_begin();

  if v_diff <> 0 then
    v_rate := erp.resolve_rate(fa.currency_id, null, r.count_date);
    v_base_amt := round(abs(v_diff) * v_rate, 4);

    -- الأثر 1: حركة CASH_DIFFERENCE تحمل pos_session_id
    insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id, pos_session_id,
                                               source_cash_reconciliation_id, reference_type, reference_id, transaction_date, notes)
    values (fa.id, 'CASH_DIFFERENCE', case when v_diff > 0 then 'IN' else 'OUT' end, abs(v_diff), fa.currency_id, r.pos_session_id,
            r.id, 'CASH_RECON', r.id, r.count_date, r.reason);

    -- الأثر 2: القيد على CASH_OVER أو CASH_SHORT
    if v_diff > 0 then
      v_lines := jsonb_build_array(
        erp.jl_line(fa.gl_account_id, null, fa.currency_id, v_rate, v_diff, false, v_base_amt, 'زيادة صندوق'),
        erp.jl_line(erp.gl('CASH_OVER', fa.branch_id), null, fa.currency_id, v_rate, v_diff, true, v_base_amt, 'زيادة صندوق'));
    else
      v_lines := jsonb_build_array(
        erp.jl_line(erp.gl('CASH_SHORT', fa.branch_id), null, fa.currency_id, v_rate, -v_diff, false, v_base_amt, 'عجز صندوق'),
        erp.jl_line(fa.gl_account_id, null, fa.currency_id, v_rate, -v_diff, true, v_base_amt, 'عجز صندوق'));
    end if;
    v_jid := erp.post_journal(erp.local_date(r.count_date), fa.branch_id, 'جرد نقدي #' || r.id, 'CASH_RECON', r.id, v_lines);
  end if;

  update public.cash_reconciliations set status = 'POSTED', posted_at = now() where id = r.id;
  return jsonb_build_object('reconciliation_id', r.id, 'difference', v_diff, 'journal_id', v_jid);
end $function$;

CREATE OR REPLACE FUNCTION public.reverse_cash_reconciliation(p_id bigint, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  r public.cash_reconciliations; nr public.cash_reconciliations; fa public.financial_accounts;
  v_diff numeric; v_oj bigint; v_rj bigint; v_note text; v_session bigint; v_sess_status text;
begin
  if auth.uid() is null then
    if not erp.is_service_context() then
      perform erp.raise_err('ERP16','PERMISSION_DENIED','يجب تسجيل الدخول لتنفيذ هذه العملية');
    end if;
  elsif not (erp.has_permission('accounting.post') or (erp.has_permission('reconcile.cash') and erp.has_permission('pos.manage'))) then
    perform erp.raise_err('ERP16','PERMISSION_DENIED','لا تملك صلاحية عكس الجرد النقدي','accounting.post | reconcile.cash+pos.manage');
  end if;
  select d.* into r from public.cash_reconciliations d where d.id=p_id
    and ((auth.uid() is null and erp.is_service_context()) or (
      exists(select 1 from public.financial_accounts f where f.id=d.financial_account_id and (f.branch_id is null or erp.can_access_branch(f.branch_id,true)))
      and (d.pos_session_id is null or exists(select 1 from public.pos_sessions s join public.pos_terminals t on t.id=s.pos_terminal_id
        where s.id=d.pos_session_id and erp.can_access_branch(t.branch_id,true))))) for update;
  if r.id is null then perform erp.raise_err('ERP16','PERMISSION_DENIED','Cash reconciliation unavailable in operating scope'); end if;
  select * into fa from public.financial_accounts where id = r.financial_account_id;
  if fa.branch_id is not null then perform erp.require_branch(fa.branch_id); end if;
  if r.status <> 'POSTED' then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION', format('لا يُعكس إلا جرد نقدي مُرحَّل (حالته %s)', r.status));
  end if;
  if r.reversal_of_id is not null then perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','المستند العكسي لا يُعكس'); end if;
  if exists (select 1 from public.cash_reconciliations x where x.reversal_of_id = r.id) then
    perform erp.raise_err('ERP02','DOC_BAD_TRANSITION','الجرد النقدي معكوس مسبقاً');
  end if;
  v_diff := r.counted_amount - r.expected_amount;
  if v_diff <> 0 then
    select j.id into v_oj from public.journal_entries j
     where j.source_type = 'CASH_RECON' and j.source_id = r.id and j.reversal_of_id is null and j.status = 'POSTED' for update;
    if v_oj is null then perform erp.raise_err('ERP22','INVALID_STATE','لا يوجد قيد مُرحَّل لهذا الجرد النقدي'); end if;
  end if;
  perform erp.assert_period_open(erp.local_date());

  -- سلوك الجلسة: لا إعادة فتح. إن كانت الجلسة OPEN تُنسب الحركة العكسية إليها، وإن كانت CLOSED تُسجَّل بلا جلسة
  select s.status into v_sess_status from public.pos_sessions s where s.id = r.pos_session_id;
  v_session := case when v_sess_status = 'OPEN' then r.pos_session_id else null end;

  v_note := 'عكس الجرد النقدي #' || r.id || coalesce(' — ' || nullif(btrim(p_reason), ''), '');
  perform erp.sys_begin();
  insert into public.cash_reconciliations (financial_account_id, pos_session_id, count_date, expected_amount, counted_amount,
                                           difference_amount, reason, status, posted_at, reversal_of_id)
  values (r.financial_account_id, r.pos_session_id, now(), r.counted_amount, r.expected_amount,
          r.expected_amount - r.counted_amount, v_note, 'POSTED', now(), r.id)
  returning * into nr;

  if v_diff <> 0 then
    insert into public.financial_transactions (financial_account_id, transaction_type, direction, amount, currency_id, pos_session_id,
                                               source_cash_reconciliation_id, reference_type, reference_id, transaction_date, notes)
    values (fa.id, 'CASH_DIFFERENCE', case when v_diff > 0 then 'OUT' else 'IN' end, abs(v_diff), fa.currency_id, v_session,
            nr.id, 'CASH_RECON', nr.id, now(), v_note);
    v_rj := erp.reverse_journal(v_oj, erp.local_date(), 'عكس جرد نقدي #' || r.id);
  end if;
  update public.cash_reconciliations set status = 'REVERSED' where id = r.id;
  return jsonb_build_object('reconciliation_id', r.id, 'reversal_reconciliation_id', nr.id, 'difference_reversed', v_diff,
                            'reversal_journal_id', v_rj, 'session_status', v_sess_status);
end $function$;
notify pgrst, 'reload schema';
