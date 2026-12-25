begin;
do $test$
declare
  u uuid;
  b bigint;
begin
  select usr.id,uba.branch_id into u,b
  from public.users usr
  join public.user_branch_access uba on uba.user_id=usr.id and uba.can_operate
  order by usr.created_at,uba.branch_id
  limit 1;
  if u is null then
    raise exception 'FX-58 test fixture missing: create an authenticated test user first';
  end if;
  if md5(pg_get_functiondef('erp.get_setting(text,bigint,uuid)'::regprocedure)) is distinct from 'c8fcfc47e68886cb3591ba3663fdc942' then
    raise exception 'Unexpected definition of erp.get_setting(text,bigint,uuid)';
  end if;
  if md5(pg_get_functiondef('erp.is_policy_setting_key(text)'::regprocedure)) is distinct from 'cb4d4f0d2ab3b649fd55ae016c9f215a' then
    raise exception 'Unexpected definition of erp.is_policy_setting_key(text)';
  end if;
  if md5(pg_get_functiondef('erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)'::regprocedure)) is distinct from '2f8b1dde3d62ee08c2e6c03f62ffa68b' then
    raise exception 'Unexpected definition of erp.resolve_purchase_rate(bigint,numeric,timestamp with time zone,text,bigint,uuid)';
  end if;
  if md5(pg_get_functiondef('public.post_money_transfer(bigint)'::regprocedure)) is distinct from '63dbf8d31a6fe395f08b2d80ad745971' then
    raise exception 'Unexpected definition of post_money_transfer(bigint)';
  end if;
  if not erp.is_policy_setting_key('FX_MAX_DEVIATION_PERCENT') then
    raise exception 'Missing policy flag';
  end if;
  insert into public.settings(scope_type,user_id,setting_key,value_text)
  values ('USER',u,'FX_MAX_DEVIATION_PERCENT','99');
  insert into public.settings(scope_type,branch_id,setting_key,value_text)
  values ('BRANCH',b,'FX_MAX_DEVIATION_PERCENT','3');
  if erp.fx_max_deviation_percent(null,u) is distinct from 2 then
    raise exception 'User override bypassed global deviation cap';
  end if;
  if erp.fx_max_deviation_percent(b,u) is distinct from 3 then
    raise exception 'Branch policy override was not retained ahead of the global default';
  end if;
end
$test$;

do $transfer$
declare
  v_user uuid;
  v_branch bigint;
  v_from_account bigint;
  v_to_account bigint;
  v_transfer_id bigint;
  v_journal_id bigint;
  v_at timestamptz:=now();
  v_to_rate numeric;
  v_to_amount numeric;
  v_result jsonb;
  v_debit numeric;
  v_credit numeric;
  v_gain_credit numeric;
  v_movements integer;
begin
  select usr.id,uba.branch_id,fa_from.id,fa_to.id
    into v_user,v_branch,v_from_account,v_to_account
  from public.users usr
  join public.user_roles ur on ur.user_id=usr.id
  join public.role_permissions rp on rp.role_id=ur.role_id
  join public.permissions p on p.id=rp.permission_id
  join public.user_branch_access uba on uba.user_id=usr.id and uba.can_operate
  join public.financial_accounts fa_from
    on fa_from.branch_id=uba.branch_id
   and fa_from.currency_id=erp.base_currency_id()
   and fa_from.is_active and fa_from.gl_account_id is not null
  join public.financial_accounts fa_to
    on fa_to.branch_id=uba.branch_id
   and fa_to.currency_id<>erp.base_currency_id()
   and fa_to.is_active and fa_to.gl_account_id is not null
  where p.code='finance.manage'
  order by usr.created_at,uba.branch_id
  limit 1;
  if v_user is null then
    raise exception 'FX-58 transfer fixture missing: finance.manage user with active base/foreign accounts and branch access required';
  end if;
  perform set_config('request.jwt.claim.sub',v_user::text,true);
  perform set_config('request.jwt.claims',jsonb_build_object('sub',v_user,'role','authenticated')::text,true);
  v_to_rate:=erp.resolve_rate(
    (select currency_id from public.financial_accounts where id=v_to_account),
    null,v_at);
  if v_to_rate is null or v_to_rate<=0 then
    raise exception 'FX-58 transfer fixture missing: approved foreign-currency quote required';
  end if;
  v_to_amount:=2/v_to_rate;
  insert into public.money_transfers(
    from_account_id,to_account_id,from_amount,to_amount,exchange_rate,
    transfer_date,status,notes
  ) values (
    v_from_account,v_to_account,1,v_to_amount,v_to_amount,
    v_at,'DRAFT','FX-58 rollback acceptance'
  ) returning id into v_transfer_id;
  v_result:=public.post_money_transfer(v_transfer_id);
  if (v_result->>'transfer_id')::bigint is distinct from v_transfer_id
     or (v_result->>'fx_difference_base')::numeric<=0 then
    raise exception 'FX-58 transfer did not return the expected positive FX difference';
  end if;
  if (select status from public.money_transfers where id=v_transfer_id)<>'POSTED' then
    raise exception 'FX-58 transfer did not post';
  end if;
  v_journal_id:=(v_result->>'journal_id')::bigint;
  select coalesce(sum(debit_base),0),coalesce(sum(credit_base),0)
    into v_debit,v_credit
  from public.journal_entry_lines where journal_entry_id=v_journal_id;
  if v_debit<>v_credit then
    raise exception 'FX-58 transfer journal is unbalanced: debit %, credit %',v_debit,v_credit;
  end if;
  select coalesce(sum(credit_base),0) into v_gain_credit
  from public.journal_entry_lines
  where journal_entry_id=v_journal_id
    and gl_account_id=erp.gl('FX_GAIN',v_branch);
  if v_gain_credit<=0 then
    raise exception 'FX-58 transfer did not post the expected FX gain line';
  end if;
  select count(*) into v_movements
  from public.financial_transactions where source_money_transfer_id=v_transfer_id;
  if v_movements<>2 then
    raise exception 'FX-58 transfer expected two financial movements, got %',v_movements;
  end if;
end
$transfer$;

rollback;
