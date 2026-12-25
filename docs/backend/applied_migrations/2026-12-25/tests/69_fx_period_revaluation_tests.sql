-- Test project mgtkjmkaydqrugvhplci only. Requires migration 69.
begin;
do $$
declare
  v_actor uuid;
  v_branch bigint;
  v_cash bigint;
  v_party bigint;
  v_syp bigint;
  v_first date;
  v_period bigint;
  v_end date;
  v_jid bigint;
  v_reversed bigint;
  v_draft jsonb;
  v_base bigint:=erp.base_currency_id();
begin
  perform set_config('request.jwt.claim.sub','',true);
  perform set_config('request.jwt.claims','{}',true);
  begin
    perform public.get_fx_period_revaluation(1);
    raise exception 'Anonymous revaluation access accepted';
  exception when sqlstate 'ERP16' then null;
  end;
  select id into strict v_syp from public.currencies where code='SYP' and is_active;
  select u.id,f.branch_id,f.gl_account_id into v_actor,v_branch,v_cash
  from public.financial_accounts f
  join public.user_branch_access a on a.branch_id=f.branch_id and a.can_operate
  join public.users u on u.id=a.user_id join auth.users au on au.id=u.id
  where f.currency_id=v_syp and f.type='CASH' and f.is_active and f.gl_account_id is not null and u.is_active
  order by f.id,u.id limit 1;
  if v_actor is null then raise exception 'Revaluation fixture requires an eligible operator and SYP cash account'; end if;
  perform set_config('request.jwt.claim.sub',v_actor::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_actor,'role','authenticated')::text,true);

  select min(start_date) into v_first from public.fiscal_periods;
  v_end:=v_first-2;
  insert into public.fiscal_periods(name,start_date,end_date,status)
  values ('FX test valuation',v_end,v_end,'OPEN') returning id into v_period;
  insert into public.fiscal_periods(name,start_date,end_date,status)
  values ('FX test reversal',v_end+1,v_end+1,'OPEN');
  insert into public.parties(party_type,code,name)
  values('COMPANY','T-'||replace(gen_random_uuid()::text,'-',''),'FX revaluation fixture') returning id into v_party;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,buy_quote,
    book_quote,sell_quote,rate_date,is_approved,source,note)
  values(v_base,v_syp,190,185,190,195,(v_end::timestamp at time zone 'UTC')-interval '12 hours',
    true,'manual','FX period fixture');
  perform erp.sys_begin();
  perform erp.post_journal(v_end,v_branch,'FX revaluation fixture','FX_REVALUATION_FIXTURE',v_party,
    '[]'::jsonb||
    erp.jl_line(v_cash,null,v_syp,1::numeric/152,1520,false,10,'Cash test')||
    erp.jl_line(erp.gl('AR_CUSTOMERS',v_branch),v_party,v_syp,1::numeric/152,1520,false,10,'Receivable test')||
    erp.jl_line(erp.gl('AP_SUPPLIERS',v_branch),v_party,v_syp,1::numeric/152,1520,true,10,'Payable test')||
    erp.jl_line(erp.gl('OPENING_BALANCE_EQUITY',v_branch),null,v_base,1,10,true,10,'Opening fixture'));

  perform public.save_fx_period_revaluation(v_branch,v_period);
  v_draft:=public.get_fx_period_revaluation(v_branch,v_period)->'draft';
  if v_draft->>'journal_id' is not null
    or not exists(select 1 from jsonb_array_elements(v_draft->'positions') p
      where (p->>'gl')::bigint=v_cash and (p->>'adjustment')::numeric=-2)
    or not exists(select 1 from jsonb_array_elements(v_draft->'positions') p
      where (p->>'gl')::bigint=erp.gl('AR_CUSTOMERS',v_branch) and (p->>'adjustment')::numeric=-2)
    or not exists(select 1 from jsonb_array_elements(v_draft->'positions') p
      where (p->>'gl')::bigint=erp.gl('AP_SUPPLIERS',v_branch) and (p->>'adjustment')::numeric=2) then
    raise exception 'Incorrect book revaluation draft for cash, receivable or payable';
  end if;
  v_jid:=public.post_fx_period_revaluation(v_branch,v_period);
  if v_jid is distinct from public.post_fx_period_revaluation(v_branch,v_period)
    or exists(select 1 from public.journal_entry_lines where journal_entry_id=v_jid and currency_id<>v_base)
    or not exists(select 1 from public.journal_entry_lines where journal_entry_id=v_jid
      and gl_account_id=erp.gl('FX_GAIN',v_branch) and credit_base=2)
    or (select sum(debit_base) from public.journal_entry_lines where journal_entry_id=v_jid
      and gl_account_id=erp.gl('FX_LOSS',v_branch)) is distinct from 4::numeric then
    raise exception 'Revaluation journal lacks correct gain/loss or changes foreign balances';
  end if;

  v_reversed:=public.reverse_fx_period_revaluation(v_branch,v_period);
  if v_reversed is distinct from public.reverse_fx_period_revaluation(v_branch,v_period)
     or not exists(select 1 from public.journal_entries
       where id=v_reversed and reversal_of_id=v_jid and entry_date=v_end+1 and status='POSTED')
     or exists(
        select gl_account_id,party_id,debit_base,credit_base from public.journal_entry_lines where journal_entry_id=v_jid
        except all
        select gl_account_id,party_id,credit_base,debit_base from public.journal_entry_lines where journal_entry_id=v_reversed
     )
     or exists(
       select journal_entry_id from public.journal_entry_lines where journal_entry_id in(v_jid,v_reversed)
       group by journal_entry_id having sum(debit_base)<>sum(credit_base) or sum(debit_base)<=0
     ) then
    raise exception 'Revaluation reversal was not balanced, exact and dated the first day of the next period';
  end if;
end
$$;
rollback;
