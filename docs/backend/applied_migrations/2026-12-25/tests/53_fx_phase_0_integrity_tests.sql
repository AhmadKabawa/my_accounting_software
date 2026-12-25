-- FX phase 0 SQL acceptance tests. Run after migration; all fixtures are rolled back.
begin;

create temp table fx0_test_users(manual_user uuid,manager_user uuid,branch_id bigint);
create function pg_temp.fx0_assert(p_ok boolean,p_message text)
returns void language plpgsql as $$
begin
  if not coalesce(p_ok,false) then raise exception 'FX0_ASSERT: %',p_message; end if;
end $$;
create function pg_temp.fx0_expect_error(p_sql text,p_code text)
returns void language plpgsql as $$
declare v_state text; v_message text;
begin
  execute p_sql;
  raise exception using errcode='P0001',message='FX0_EXPECTED_ERROR_MISSING';
exception when others then
  get stacked diagnostics v_state=returned_sqlstate,v_message=message_text;
  if v_state='P0001' and v_message='FX0_EXPECTED_ERROR_MISSING' then
    raise exception 'FX0_ASSERT: expected SQLSTATE % but statement succeeded',p_code;
  end if;
  if v_state<>p_code then
    raise exception 'FX0_ASSERT: expected SQLSTATE %, got %: %',p_code,v_state,v_message;
  end if;
end $$;

do $fixtures$
declare
  v_manual uuid:=gen_random_uuid();
  v_manager uuid:=gen_random_uuid();
  v_manual_party bigint;
  v_manager_party bigint;
  v_manual_employee bigint;
  v_manager_employee bigint;
  v_manual_role bigint;
  v_manager_role bigint;
  v_fx_manual bigint;
  v_fx_manage bigint;
  v_pv bigint;
  v_pc bigint;
  v_pp bigint;
  v_branch bigint;
begin
  select id into v_branch from public.branches where is_active order by id limit 1;
  if v_branch is null then
    raise exception 'FX0_TEST_PREREQUISITE: an active branch is required';
  end if;

  select id into v_fx_manual from public.permissions where code='fx.rate.manual';
  select id into v_fx_manage from public.permissions where code='fx.rate.manage';
  select id into v_pv from public.permissions where code='purchasing.view';
  select id into v_pc from public.permissions where code='purchasing.create';
  select id into v_pp from public.permissions where code='purchasing.post';
  if v_fx_manual is null or v_fx_manage is null or v_pv is null or v_pc is null or v_pp is null then
    raise exception 'FX0_TEST_PREREQUISITE: required permission catalog entries are missing';
  end if;

  insert into auth.users(id,aud,role,email,encrypted_password,email_confirmed_at,
    raw_app_meta_data,raw_user_meta_data)
  values
    (v_manual,'authenticated','authenticated','fx0-manual-'||v_manual||'@example.invalid',
      '',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{}'::jsonb),
    (v_manager,'authenticated','authenticated','fx0-manager-'||v_manager||'@example.invalid',
      '',now(),'{"provider":"email","providers":["email"]}'::jsonb,'{}'::jsonb);

  insert into public.parties(code,party_type,name)
  values ('FX0-'||substr(v_manual::text,1,8),'PERSON','FX0 manual test employee')
  returning id into v_manual_party;
  insert into public.parties(code,party_type,name)
  values ('FX0-'||substr(v_manager::text,1,8),'PERSON','FX0 manager test employee')
  returning id into v_manager_party;

  insert into public.employees(party_id,employee_code,branch_id)
  values (v_manual_party,'FX0-'||substr(v_manual::text,1,8),v_branch)
  returning id into v_manual_employee;
  insert into public.employees(party_id,employee_code,branch_id)
  values (v_manager_party,'FX0-'||substr(v_manager::text,1,8),v_branch)
  returning id into v_manager_employee;

  insert into public.users(id,employee_id,username,email,is_active)
  values
    (v_manual,v_manual_employee,'fx0_manual_'||substr(v_manual::text,1,8),
      'fx0-manual-'||v_manual||'@example.invalid',true),
    (v_manager,v_manager_employee,'fx0_manager_'||substr(v_manager::text,1,8),
      'fx0-manager-'||v_manager||'@example.invalid',true);

  insert into public.roles(code,name,is_system_role,is_active)
  values ('FX0_MANUAL_'||substr(v_manual::text,1,8),'FX0 manual rate test',false,true)
  returning id into v_manual_role;
  insert into public.roles(code,name,is_system_role,is_active)
  values ('FX0_MANAGER_'||substr(v_manager::text,1,8),'FX0 rate manager test',false,true)
  returning id into v_manager_role;

  insert into public.role_permissions(role_id,permission_id)
  values
    (v_manual_role,v_fx_manual),(v_manual_role,v_pv),(v_manual_role,v_pc),(v_manual_role,v_pp),
    (v_manual_role,(select id from public.permissions where code='finance.payments')),
    (v_manual_role,(select id from public.permissions where code='finance.expenses')),
    (v_manual_role,(select id from public.permissions where code='sales.create')),
    (v_manual_role,(select id from public.permissions where code='sales.post')),
    (v_manager_role,v_fx_manage),(v_manager_role,v_pv),(v_manager_role,v_pc),(v_manager_role,v_pp),
    (v_manager_role,(select id from public.permissions where code='finance.payments')),
    (v_manager_role,(select id from public.permissions where code='finance.expenses')),
    (v_manager_role,(select id from public.permissions where code='sales.create')),
    (v_manager_role,(select id from public.permissions where code='sales.post'));
  insert into public.user_roles(user_id,role_id)
  values (v_manual,v_manual_role),(v_manager,v_manager_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values (v_manual,v_branch,true,true),(v_manager,v_branch,true,true);
  insert into pg_temp.fx0_test_users values(v_manual,v_manager,v_branch);
end
$fixtures$;

grant select on pg_temp.fx0_test_users to authenticated;
grant execute on function pg_temp.fx0_assert(boolean,text) to authenticated;
grant execute on function pg_temp.fx0_expect_error(text,text) to authenticated;

-- RLS, approval separation, rate_date ordering, end-of-day lookup and stale warning.
set local role authenticated;
do $rate_rls$
declare
  v_manual uuid; v_manager uuid; v_branch bigint;
  v_first bigint; v_canonical bigint; v_second bigint; v_manual_rate bigint;
  v_end timestamptz; v_before timestamptz; v_expected numeric; v_json jsonb;
begin
  select manual_user,manager_user,branch_id into v_manual,v_manager,v_branch
  from pg_temp.fx0_test_users;
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,v_manual),''),'UTC'))
    - interval '1 microsecond';
  v_before:=v_end-interval '1 hour';

  perform set_config('request.jwt.claim.sub',v_manager::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_manager::text,'role','authenticated')::text,true);
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note)
  values (1,2,5000,v_before-interval '1 minute',true,'manual','FX0 earlier canonical')
  returning id into v_first;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note)
  values (1,2,5050,v_before,true,'manual','FX0 canonical at tie time')
  returning id into v_canonical;
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note)
  values (2,1,1::numeric/5100,v_before,true,'manual','FX0 tie second') returning id into v_second;
  perform pg_temp.fx0_assert(v_second>v_canonical and v_canonical>v_first,
    'rate fixture ids are not increasing');

  -- A later approved row just after the configured local day must be excluded.
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note)
  values (1,2,5200,v_end+interval '1 minute',true,'manual','FX0 next local day');

  perform set_config('request.jwt.claim.sub',v_manual::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_manual::text,'role','authenticated')::text,true);
  insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source,note)
  values (1,2,5300,v_end+interval '2 hours',false,'manual','FX0 unapproved manual')
  returning id into v_manual_rate;
  update public.exchange_rates set note='FX0 edited by manual user' where id=v_manual_rate;
  perform pg_temp.fx0_assert(
    (select note='FX0 unapproved manual' from public.exchange_rates where id=v_manual_rate),
    'manual user changed an immutable rate note');
  update public.exchange_rates set rate=5350 where id=v_manual_rate;
  perform pg_temp.fx0_assert(
    (select rate=5300 from public.exchange_rates where id=v_manual_rate),
    'manual user changed an immutable rate value');
  delete from public.exchange_rates where id=v_manual_rate;
  perform pg_temp.fx0_assert(
    exists(select 1 from public.exchange_rates where id=v_manual_rate),
    'manual user deleted an immutable rate');
  update public.exchange_rates set is_approved=true where id=v_manual_rate;
  perform pg_temp.fx0_assert(
    (select is_approved=false from public.exchange_rates where id=v_manual_rate),
    'manual-only user approved a rate');

  perform set_config('request.jwt.claim.sub',v_manager::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_manager::text,'role','authenticated')::text,true);
  update public.exchange_rates set is_approved=true where id=v_manual_rate;
  perform pg_temp.fx0_expect_error(
    format('update public.exchange_rates set rate=5351 where id=%s',v_manual_rate),'ERP06'
  );
  perform pg_temp.fx0_expect_error(
    format('update public.exchange_rates set note=''manager note edit'' where id=%s',v_manual_rate),'ERP06'
  );
  perform pg_temp.fx0_assert(
    not exists(select 1 from pg_policies where schemaname='public'
      and tablename='exchange_rates' and policyname='p_delete'),
    'exchange_rates still has a DELETE policy');
  perform pg_temp.fx0_assert(
    exists(select 1 from pg_policies where schemaname='public'
      and tablename='exchange_rates' and policyname='p_update'
      and qual ilike '%fx.rate.manage%' and with_check ilike '%fx.rate.manage%'
      and qual not ilike '%fx.rate.manual%' and with_check not ilike '%fx.rate.manual%'),
    'exchange_rates UPDATE policy is not manager-only');

  perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',current_setting('request.jwt.claim.sub'),'role','authenticated')::text,true);
  perform pg_temp.fx0_expect_error(
    format('insert into public.exchange_rates(from_currency_id,to_currency_id,rate,rate_date,is_approved,source) values (1,2,5400,%L::timestamptz,false,''manual'')',
      v_end+interval '3 hours'),'ERP16'
  );

  perform set_config('request.jwt.claim.sub',v_manual::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_manual::text,'role','authenticated')::text,true);
  v_expected:=erp.get_rate(2,1,v_end);
  perform pg_temp.fx0_assert(round(v_expected,8)=round(1::numeric/5100,8),
    'get_rate did not choose rate_date DESC, id DESC');
  v_json:=public.get_purchase_fx_rate(2,date '2999-01-02',v_branch);
  perform pg_temp.fx0_assert((v_json->>'rate_id')::bigint=v_canonical,
    'purchase quote did not choose the latest canonical rate at local day end');
  perform pg_temp.fx0_assert((v_json->>'is_stale')::boolean=false,
    'same-day quote unexpectedly marked stale');
  v_json:=public.get_purchase_fx_rate(2,date '2999-01-05',v_branch);
  perform pg_temp.fx0_assert((v_json->>'is_stale')::boolean=true,
    'old quote was not marked stale after FX_MAX_AGE_HOURS');
  v_json:=public.get_fx_rate(2,v_end,v_branch);
  perform pg_temp.fx0_assert((v_json->>'rate_id')::bigint=v_canonical,
    'timestamp quote did not use the latest canonical rate at the transaction time');
  v_json:=public.get_fx_rate(2,v_end+interval '3 hours',v_branch);
  perform pg_temp.fx0_assert((v_json->>'rate_id')::bigint=v_manual_rate,
    'timestamp quote did not include the latest rate available at transaction time');
  perform pg_temp.fx0_expect_error(
    format('select public.get_fx_rate(2,%L::timestamptz,2)',v_end),
    'ERP16'
  );
  perform pg_temp.fx0_expect_error(
    'select public.get_purchase_fx_rate(2,date ''2999-01-02'',2)',
    'ERP16'
  );
end
$rate_rls$;
reset role;
select set_config('request.jwt.claim.sub','',true);
select set_config('request.jwt.claims','{}',true);

-- Resolver, wire precision, currency tolerance, and historical draft protection.
do $core$
declare
  v_end timestamptz; v_expected numeric; v_returned numeric; v_base numeric;
  v_branch bigint; v_invoice28 numeric; v_invoice_currency bigint;
  v_invoice_branch bigint; v_invoice_date date; v_invoice_at timestamptz; v_def text;
begin
  select branch_id into v_branch from pg_temp.fx0_test_users;
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,null),''),'UTC'))
    - interval '1 microsecond';
  v_expected:=erp.get_rate(2,1,v_end);
  perform pg_temp.fx0_assert(erp.resolve_rate(1,null,v_end)=1,'USD base rate is not exactly one');
  v_returned:=erp.resolve_rate(2,round(v_expected,8),v_end);
  perform pg_temp.fx0_assert(v_returned=v_expected,'8-place client rate was not validated against full quote');
  perform pg_temp.fx0_expect_error(
    format('select erp.resolve_rate(2,0.0003,%L::timestamptz)',v_end),'ERP15');
  perform pg_temp.fx0_expect_error(
    'select erp.resolve_rate(2,null,''1900-01-01 00:00:00+00''::timestamptz)','ERP15');
  perform pg_temp.fx0_expect_error(
    format('select erp.resolve_rate(1,2,%L::timestamptz)',v_end),'ERP15');

  perform pg_temp.fx0_assert(erp.rounding_tolerance(1)=0.0001,'USD tolerance must be 0.0001');
  perform pg_temp.fx0_assert(erp.rounding_tolerance(2)=10,'SYP tolerance must follow currency increment');
  v_base:=erp.round_currency(10000000*v_expected,1);
  perform pg_temp.fx0_assert(v_base>0,'large SYP conversion failed');

  v_def:=regexp_replace(pg_get_functiondef('erp.get_rate(bigint,bigint,timestamp with time zone)'::regprocedure),'\s','','g');
  perform pg_temp.fx0_assert(position('orderbye.rate_datedesc,e.iddesc' in v_def)>0,
    'get_rate missing id DESC tie-break');
  v_def:=pg_get_functiondef('public.post_purchase_invoice(bigint)'::regprocedure);
  perform pg_temp.fx0_assert(position('TIMEZONE' in v_def)>0,'purchase posting not using configured timezone');
  v_def:=pg_get_functiondef('public.refresh_draft_line_prices(bigint,bigint[])'::regprocedure);
  perform pg_temp.fx0_assert(position('s.sale_date' in v_def)>0 and position('now()' in v_def)=0,
    'refresh_draft_line_prices must use the sale timestamp');
  v_def:=pg_get_functiondef('public.save_purchase_invoice_draft(bigint,jsonb,jsonb)'::regprocedure);
  perform pg_temp.fx0_assert(position('coalesce((p_header ->> ''exchange_rate'')::numeric, 1)' in v_def)=0,
    'save_purchase_invoice_draft still defaults missing FX to one');

  select exchange_rate,currency_id,branch_id,invoice_date
    into v_invoice28,v_invoice_currency,v_invoice_branch,v_invoice_date
  from public.purchase_invoices where id=28;
  perform pg_temp.fx0_assert(v_invoice28=140,'purchase invoice 28 was modified');
  v_invoice_at:=((v_invoice_date+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_invoice_branch,null),''),'UTC'))
    - interval '1 microsecond';
  perform pg_temp.fx0_expect_error(
    format('select erp.resolve_rate(%s,%s,%L::timestamptz)',
      v_invoice_currency,v_invoice28,v_invoice_at),
    'ERP15'
  );
  perform pg_temp.fx0_assert((select column_default is null from information_schema.columns
    where table_schema='public' and table_name='sales' and column_name='exchange_rate'),
    'sales.exchange_rate still has a default');
  perform pg_temp.fx0_assert((select column_default is null from information_schema.columns
    where table_schema='public' and table_name='expenses' and column_name='exchange_rate'),
    'expenses.exchange_rate still has a default');
  perform pg_temp.fx0_assert((select column_default is null from information_schema.columns
    where table_schema='public' and table_name='purchase_invoices' and column_name='exchange_rate'),
    'purchase_invoices.exchange_rate still has a default');
  perform pg_temp.fx0_assert(not has_function_privilege('authenticated',
    'erp.post_journal(date,bigint,text,text,bigint,jsonb,bigint)','execute'),
    'authenticated can directly execute internal post_journal');
  v_def:=regexp_replace(pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure),'\s','','g');
  perform pg_temp.fx0_assert(
    position('erp.rounding_tolerance(v_base)' in v_def)>0,
    'payment posting is not using currency-aware allocation tolerance');
  perform pg_temp.fx0_assert(
    position('v_tol_d:=0.02' in v_def)>0,
    'payment refunds no longer retain their historical tolerance');
end
$core$;

-- Manual purchase override and server-owned audit metadata.
create temp table fx0_purchase_probe(
  doc_status text,branch_id bigint,currency_id bigint,exchange_rate numeric,
  invoice_date date,exchange_rate_reason text,exchange_rate_reference numeric,
  exchange_rate_reference_id bigint,exchange_rate_set_by uuid
);
create trigger fx0_purchase_probe_guard
before insert or update of currency_id,exchange_rate,invoice_date,exchange_rate_reason,
  exchange_rate_reference,exchange_rate_reference_id,exchange_rate_set_by
on fx0_purchase_probe for each row execute function erp.purchase_invoice_fx_guard();

grant insert,select on fx0_purchase_probe to authenticated;
set local role authenticated;
do $purchase_override$
declare
  v_manual uuid; v_branch bigint; v_end timestamptz; v_expected numeric;
  v_row fx0_purchase_probe%rowtype;
begin
  select manual_user,branch_id into v_manual,v_branch from pg_temp.fx0_test_users;
  perform set_config('request.jwt.claim.sub',v_manual::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',v_manual::text,'role','authenticated')::text,true);
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,v_manual),''),'UTC'))
    - interval '1 microsecond';
  v_expected:=erp.get_rate(2,1,v_end);

  insert into fx0_purchase_probe(doc_status,branch_id,currency_id,exchange_rate,invoice_date,exchange_rate_reason)
  values ('DRAFT',v_branch,2,v_expected*1.01,date '2999-01-02','supplier invoice quote')
  returning * into v_row;
  perform pg_temp.fx0_assert(v_row.exchange_rate_set_by=v_manual,'manual rate user not stored');
  perform pg_temp.fx0_assert(v_row.exchange_rate_reference_id is not null
    and v_row.exchange_rate_reference=v_expected,'manual reference not stored');
  perform pg_temp.fx0_assert(v_row.exchange_rate_reason='supplier invoice quote','manual reason not stored');

  perform pg_temp.fx0_expect_error(
    format('insert into fx0_purchase_probe(doc_status,branch_id,currency_id,exchange_rate,invoice_date,exchange_rate_reason) values (''DRAFT'',%s,2,%s,''2999-01-02'',null)',
      v_branch,v_expected*1.01),'ERP22');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_purchase_probe(doc_status,branch_id,currency_id,exchange_rate,invoice_date,exchange_rate_reason) values (''DRAFT'',%s,2,%s,''2999-01-02'',''too far'')',
      v_branch,v_expected*1.03),'ERP15');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_purchase_probe(doc_status,branch_id,currency_id,exchange_rate,invoice_date,exchange_rate_reason,exchange_rate_reference,exchange_rate_reference_id,exchange_rate_set_by) values (''DRAFT'',%s,2,%s,''2999-01-02'',''forged metadata'',%s,1,%L)',
      v_branch,v_expected*1.01,v_expected,v_manual),'ERP16');

  perform set_config('request.jwt.claim.sub',gen_random_uuid()::text,true);
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub',current_setting('request.jwt.claim.sub'),'role','authenticated')::text,true);
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_purchase_probe(doc_status,branch_id,currency_id,exchange_rate,invoice_date,exchange_rate_reason) values (''DRAFT'',%s,2,%s,''2999-01-02'',''no permission'')',
      v_branch,v_expected*1.01),'ERP16');
end
$purchase_override$;
reset role;
select set_config('request.jwt.claim.sub','',true);
select set_config('request.jwt.claims','{}',true);

-- Sales and expense header/line guards.
create temp table fx0_sale_probe(currency_id bigint,exchange_rate numeric,sale_date timestamptz);
create trigger fx0_sale_probe_guard before insert or update of currency_id,exchange_rate,sale_date
on fx0_sale_probe for each row execute function erp.sale_header_fx_guard();
create temp table fx0_expense_probe(currency_id bigint,exchange_rate numeric,expense_date timestamptz,reversal_of_id bigint);
create trigger fx0_expense_probe_guard
before insert or update of currency_id,exchange_rate,expense_date,reversal_of_id
on fx0_expense_probe for each row execute function erp.expense_fx_guard();

do $header_guards$
declare v_branch bigint; v_end timestamptz; v_expected numeric;
begin
  select branch_id into v_branch from pg_temp.fx0_test_users;
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,null),''),'UTC'))
    - interval '1 microsecond';
  v_expected:=erp.get_rate(2,1,v_end);

  insert into fx0_sale_probe values (1,null,v_end);
  perform pg_temp.fx0_assert((select exchange_rate=1 from fx0_sale_probe where currency_id=1),
    'USD sale header not set to one');
  insert into fx0_sale_probe values (2,round(v_expected,8),v_end);
  perform pg_temp.fx0_assert((select exchange_rate=v_expected from fx0_sale_probe where currency_id=2),
    'sale header did not store full approved rate');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_sale_probe values (2,0.0003,%L::timestamptz)',v_end),'ERP15');

  insert into fx0_expense_probe values (1,null,v_end,null);
  perform pg_temp.fx0_assert((select exchange_rate=1 from fx0_expense_probe where currency_id=1),
    'USD expense not set to one');
  insert into fx0_expense_probe values (2,round(v_expected,8),v_end,null);
  perform pg_temp.fx0_assert((select exchange_rate=v_expected from fx0_expense_probe where currency_id=2),
    'expense did not store full approved rate');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_expense_probe values (2,0.0003,%L::timestamptz,null)',v_end),'ERP15');
  insert into fx0_expense_probe values (2,0.123,v_end,999999);
  perform pg_temp.fx0_assert((select exchange_rate=0.123 from fx0_expense_probe where reversal_of_id=999999),
    'expense reversal snapshot was modified');
end
$header_guards$;

-- Sale item cross-rate uses one direction and the sale timestamp.
create temp table fx0_sale_item_probe(
  sale_id bigint,list_price_currency_id bigint,list_price numeric,
  price_exchange_rate numeric,unit_price numeric
);
create trigger fx0_sale_item_probe_guard
before insert or update of sale_id,list_price,list_price_currency_id,price_exchange_rate,unit_price
on fx0_sale_item_probe for each row execute function erp.sale_item_fx_guard();

do $sale_item_guard$
declare
  v_branch bigint;
  v_end timestamptz;
  v_sale_id bigint;
  v_variant bigint;
  v_warehouse bigint;
  v_local_list_price constant numeric:=5050;
  v_expected constant numeric:=1/v_local_list_price;
  v_saved_rate numeric;
begin
  select branch_id into v_branch from pg_temp.fx0_test_users;
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,null),''),'UTC'))
    - interval '1 microsecond';
  insert into public.sales(branch_id,invoice_number,sale_date,currency_id,total_amount)
  values (v_branch,'FX0-'||replace(gen_random_uuid()::text,'-',''),v_end-interval '30 minutes',1,0)
  returning id into v_sale_id;
  insert into fx0_sale_item_probe values(v_sale_id,2,v_local_list_price,round(v_expected,8),1);
  perform pg_temp.fx0_assert(
    (select price_exchange_rate=v_expected from fx0_sale_item_probe where sale_id=v_sale_id),
    'sale item did not persist the full one-direction cross-rate');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_sale_item_probe values (%s,2,%s,5100,1)',v_sale_id,v_local_list_price),'ERP24');

  select id into v_variant from public.product_variants where is_active order by id limit 1;
  select id into v_warehouse from public.warehouses
  where branch_id=v_branch and is_active and is_sellable order by id limit 1;
  if v_variant is null or v_warehouse is null then
    raise exception 'FX0_TEST_PREREQUISITE: active variant and sellable branch warehouse are required';
  end if;
  insert into public.sale_items(
    sale_id,variant_id,warehouse_id,quantity,list_price,list_price_currency_id,
    price_exchange_rate,unit_price,discount,tax_amount,total_price
  ) values (
    v_sale_id,v_variant,v_warehouse,1,v_local_list_price,2,round(v_expected,8),1,0,0,1
  ) returning price_exchange_rate into v_saved_rate;
  perform pg_temp.fx0_assert(v_saved_rate=round(v_expected,8),
    'real sale_items trigger chain did not store the canonical FX rate at column precision');
end
$sale_item_guard$;

-- Payment lines, allocations and cashbox transfers.
create temp table fx0_payment_line_probe(
  payment_id bigint,currency_id bigint,exchange_rate numeric,line_type text,parent_line_id bigint
);
create trigger fx0_payment_line_probe_guard
before insert or update of payment_id,currency_id,exchange_rate,line_type,parent_line_id
on fx0_payment_line_probe for each row execute function erp.payment_line_fx_guard();

create temp table fx0_payment_allocation_probe(
  payment_id bigint,allocation_type text,source_currency_id bigint,debt_currency_id bigint,
  source_amount numeric,settled_amount numeric,exchange_rate numeric,
  payment_line_id bigint,parent_allocation_id bigint
);
create trigger fx0_payment_allocation_probe_guard
before insert or update of payment_id,allocation_type,source_currency_id,debt_currency_id,
  source_amount,settled_amount,exchange_rate,payment_line_id,parent_allocation_id
on fx0_payment_allocation_probe for each row execute function erp.payment_allocation_fx_guard();

create temp table fx0_transfer_probe(
  from_account_id bigint,to_account_id bigint,from_amount numeric,to_amount numeric,exchange_rate numeric
);
create trigger fx0_transfer_probe_guard
before insert or update of from_account_id,to_account_id,from_amount,to_amount,exchange_rate
on fx0_transfer_probe for each row execute function erp.money_transfer_fx_guard();

do $payment_transfer_guards$
declare
  v_branch bigint; v_end timestamptz; v_expected numeric; v_payment bigint;
  v_usd_account bigint; v_syp_account bigint; v_usd_amount numeric;
  v_allocation_rate constant numeric:=1::numeric/5050;
begin
  select branch_id into v_branch from pg_temp.fx0_test_users;
  v_end:=((date '2999-01-02'+1)::timestamp at time zone
    coalesce(nullif(erp.get_setting('TIMEZONE',v_branch,null),''),'UTC'))
    - interval '1 microsecond';
  v_expected:=erp.get_rate(2,1,v_end);

  perform erp.sys_begin();
  insert into public.payments(branch_id,payment_type,payment_date,status)
  values (v_branch,'CUSTOMER_RECEIPT',v_end-interval '30 minutes','DRAFT')
  returning id into v_payment;

  insert into fx0_payment_line_probe values(v_payment,2,round(v_expected,8),'PAYMENT',null);
  perform pg_temp.fx0_assert(
    (select exchange_rate=v_expected from fx0_payment_line_probe where payment_id=v_payment),
    'payment line did not store full approved rate');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_payment_line_probe values (%s,2,0.0003,''PAYMENT'',null)',v_payment),'ERP15');

  v_usd_amount:=erp.round_currency(10000000*v_allocation_rate,1);
  insert into fx0_payment_allocation_probe(
    payment_id,allocation_type,source_currency_id,debt_currency_id,
    source_amount,settled_amount,exchange_rate
  ) values (v_payment,'DEBT',2,1,10000000,v_usd_amount,round(v_allocation_rate,8));
  perform pg_temp.fx0_assert(
    (select exchange_rate=v_allocation_rate from fx0_payment_allocation_probe where allocation_type='DEBT'),
    'large SYP payment allocation did not store full approved rate');
  perform pg_temp.fx0_expect_error(
    format('insert into fx0_payment_allocation_probe(payment_id,allocation_type,source_currency_id,debt_currency_id,source_amount,settled_amount,exchange_rate) values (%s,''DEBT'',2,1,10000000,%s,0.0003)',
      v_payment,v_usd_amount),'ERP15');

  insert into fx0_payment_allocation_probe(
    payment_id,allocation_type,source_currency_id,debt_currency_id,source_amount,settled_amount,exchange_rate
  ) values (v_payment,'ADVANCE',2,2,100,100,999);
  perform pg_temp.fx0_assert(
    (select exchange_rate is null from fx0_payment_allocation_probe where allocation_type='ADVANCE'),
    'advance allocation kept a client-supplied exchange rate');

  select id into v_usd_account from public.financial_accounts where currency_id=1 and is_active order by id limit 1;
  select id into v_syp_account from public.financial_accounts where currency_id=2 and is_active order by id limit 1;
  if v_usd_account is null or v_syp_account is null then
    raise exception 'FX0_TEST_PREREQUISITE: active USD and SYP financial accounts are required';
  end if;
  insert into fx0_transfer_probe values(v_usd_account,v_syp_account,100,510000,1);
  perform pg_temp.fx0_assert((select exchange_rate=5100 from fx0_transfer_probe limit 1),
    'cashbox transfer rate was not derived from entered amounts');
  insert into fx0_transfer_probe values(v_usd_account,v_usd_account,100,100,500);
  perform pg_temp.fx0_assert((select exchange_rate is null from fx0_transfer_probe where from_amount=100 and to_amount=100),
    'same-currency transfer should not persist an FX rate');
end
$payment_transfer_guards$;

rollback;
