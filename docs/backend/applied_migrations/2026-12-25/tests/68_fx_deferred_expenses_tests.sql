-- Test project mgtkjmkaydqrugvhplci only. Requires migration 68.
begin;
do $$
declare
  v_actor uuid;
  v_branch bigint;
  v_account bigint;
  v_category bigint;
  v_syp bigint;
  v_usd bigint:=erp.base_currency_id();
  v_date date;
  v_id bigint;
  v_payment bigint;
  v_request uuid:=gen_random_uuid();
  v_settlement uuid:=gen_random_uuid();
  v_jid bigint;
  v_list jsonb;
begin
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_deferred_expenses(1);
    raise exception 'Anonymous access was accepted';
  exception when sqlstate 'ERP16' then null;
  end;

  select u.id,a.branch_id,f.id into v_actor,v_branch,v_account
  from public.users u join auth.users au on au.id=u.id
  join public.user_branch_access a on a.user_id=u.id and a.can_operate
  join public.financial_accounts f on f.branch_id=a.branch_id and f.currency_id=v_usd
  where u.is_active and f.is_active and f.type='CASH' and f.gl_account_id is not null
  order by a.branch_id,u.id,f.id limit 1;
  select id into strict v_syp from public.currencies where code='SYP' and is_active;
  select c.id into v_category from public.expense_categories c join public.gl_accounts g
    on g.id=c.gl_account_id where c.is_active and g.account_type='EXPENSE' and g.is_active and g.is_postable
    order by c.id limit 1;
  if v_actor is null or v_category is null then raise exception 'Missing accrued expense test fixture'; end if;
  perform set_config('request.jwt.claim.sub',v_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);
  v_date:=erp.local_date();
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note)
  values(v_usd,v_syp,152,150,152,155,statement_timestamp()-interval '1 microsecond',true,'manual','Deferred expense FX fixture');

  v_id:=public.post_deferred_expense(v_branch,v_category,v_syp,v_date,3100,'FX accrual test',v_request);
  if v_id is distinct from public.post_deferred_expense(v_branch,v_category,v_syp,v_date,3100,'FX accrual test',v_request) then
    raise exception 'Accrual retry was not idempotent';
  end if;
  begin
    perform public.get_deferred_expenses(-1);
    raise exception 'Unscoped branch access was accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  select id into strict v_jid from public.journal_entries
    where source_type='DEFERRED_EXPENSE' and source_id=v_id and status='POSTED';
  if not exists(select 1 from public.journal_entry_lines l join public.gl_accounts a on a.id=l.gl_account_id
      where l.journal_entry_id=v_jid and a.code='2104' and l.credit=3100 and l.credit_base=round(3100::numeric/152,4))
    or not exists(select 1 from public.journal_entry_lines l join public.expense_categories c on c.gl_account_id=l.gl_account_id
      where l.journal_entry_id=v_jid and c.id=v_category and l.debit=3100 and l.debit_base=round(3100::numeric/152,4)) then
    raise exception 'Deferred expense did not post expense and accrued liability at book';
  end if;

  v_payment:=public.settle_deferred_expense(v_branch,v_id,v_account,v_date,10,v_settlement);
  if v_payment is distinct from public.settle_deferred_expense(v_branch,v_id,v_account,v_date,10,v_settlement)
    or not exists(select 1 from erp.deferred_expense_settlements where id=v_payment
      and settlement_rate=155 and settled_amount=1550 and source_book_quote=1) then
    raise exception 'Payment did not preserve the SELL conversion and its idempotency';
  end if;
  select id into strict v_jid from public.journal_entries
    where source_type='DEFERRED_EXPENSE_PAYMENT' and source_id=v_payment and status='POSTED';
  if not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_jid
      and gl_account_id=erp.gl('FX_GAIN',v_branch) and round(credit_base,2)=0.20)
    or not exists(select 1 from public.financial_transactions where transaction_type='EXPENSE'
      and financial_account_id=v_account and direction='OUT' and reference_type='DEFERRED_EXPENSE_PAYMENT'
      and reference_id=v_payment and amount=10) then
    raise exception 'Payment did not post the realized gain and cash movement';
  end if;
  begin
    perform public.settle_deferred_expense(v_branch,v_id,v_account,v_date,11,gen_random_uuid());
    raise exception 'Settlement accepted an overpayment';
  exception when sqlstate 'ERP22' then null;
  end;
  perform public.settle_deferred_expense(v_branch,v_id,v_account,v_date,10,gen_random_uuid());
  v_list:=public.get_deferred_expenses(v_branch);
  if not exists(select 1 from jsonb_array_elements(v_list->'documents') d
    where (d->>'id')::bigint=v_id and (d->>'remaining')::numeric=0) then
    raise exception 'Full settlement did not clear the remaining amount';
  end if;
  if exists(
    select 1 from public.journal_entries e join public.journal_entry_lines l on l.journal_entry_id=e.id
    where (e.source_type='DEFERRED_EXPENSE' and e.source_id=v_id)
      or (e.source_type='DEFERRED_EXPENSE_PAYMENT' and e.source_id in (
        select id from erp.deferred_expense_settlements where accrual_id=v_id))
    group by e.id having sum(l.debit_base)<>sum(l.credit_base) or sum(l.debit_base)<=0
  ) then raise exception 'Unbalanced deferred expense or payment journal'; end if;
end
$$;
rollback;
