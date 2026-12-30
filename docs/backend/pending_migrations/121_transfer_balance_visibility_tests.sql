-- Run after installing the candidate inside an outer transaction ending with ROLLBACK.
create function pg_temp.drawer_actor(p_role bigint,p_branch bigint,p_terminal bigint)
returns uuid language plpgsql as $$
declare
  actor uuid:=gen_random_uuid();
  tag text:='pos-drawer-'||actor::text;
  party_id bigint;
  employee_id bigint;
begin
  insert into auth.users(id,email,aud,role)
  values(actor,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
  insert into public.employees(party_id,branch_id) values(party_id,p_branch) returning id into employee_id;
  insert into public.users(id,employee_id,username,email)
  values(actor,employee_id,'td_'||replace(actor::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(actor,p_role);
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
  values(actor,p_branch,true,true);
  if p_terminal is not null then
    insert into public.user_pos_terminals(user_id,pos_terminal_id,is_default)
    values(actor,p_terminal,true);
  end if;
  return actor;
end $$;

create function pg_temp.drawer_jwt(p_actor uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_actor::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_actor,'role','authenticated')::text,true)
$$;

do $balance_roles$
declare
  v_branch bigint;
  outside_branch bigint;
  bank_id bigint;
  owner_party bigint;
  owner_role bigint;
  manager_role bigint;
  viewer_role bigint;
  combined_role bigint;
  reason_id bigint;
  pay_id bigint;
  actor uuid;
  manager uuid;
  viewer uuid;
  combined_viewer uuid;
  outsider uuid;
  tag text:='transferbal_'||left(replace(gen_random_uuid()::text,'-',''),15);
  base_currency bigint:=erp.base_currency_id();
  actual_bank numeric;
  viewer_balance numeric;
  stage_amount numeric:=4;
begin
  select t.branch_id,a.account_id into strict v_branch,bank_id
  from public.pos_terminals t cross join lateral erp.pos_tender_accounts(t.id) a
  join public.financial_accounts fa on fa.id=a.account_id and fa.branch_id=t.branch_id
  where t.is_active and a.account_type='BANK' and a.currency_id=base_currency
  order by t.id limit 1;
  select min(id) into strict outside_branch from public.branches where id<>v_branch;
  if outside_branch is null then raise exception 'Second branch fixture is unavailable'; end if;

  insert into public.roles(code,name) values(tag||'_post',tag) returning id into owner_role;
  insert into public.roles(code,name) values(tag||'_manage',tag) returning id into manager_role;
  insert into public.roles(code,name) values(tag||'_view',tag) returning id into viewer_role;
  insert into public.roles(code,name) values(tag||'_combined',tag) returning id into combined_role;
  insert into public.role_permissions(role_id,permission_id)
    select owner_role,id from public.permissions where code in ('finance.payments','owner.transactions')
    union all select manager_role,id from public.permissions where code='finance.manage'
    union all select viewer_role,id from public.permissions where code='finance.view'
    union all select combined_role,id from public.permissions where code in ('finance.view','finance.manage');
  actor:=pg_temp.drawer_actor(owner_role,v_branch,null);
  manager:=pg_temp.drawer_actor(manager_role,v_branch,null);
  viewer:=pg_temp.drawer_actor(viewer_role,v_branch,null);
  outsider:=pg_temp.drawer_actor(viewer_role,outside_branch,null);
  combined_viewer:=pg_temp.drawer_actor(combined_role,v_branch,null);
  select r.id into strict reason_id from public.payment_reasons r
    where r.payment_type='OWNER_CONTRIBUTION' and r.is_active and r.gl_account_id is not null
    order by r.id limit 1;
  select coalesce(sum(case t.direction when 'IN' then t.amount else -t.amount end),0)
    into actual_bank from public.financial_transactions t where t.financial_account_id=bank_id;
  if actual_bank = -stage_amount then stage_amount:=5; end if;
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into owner_party;
  insert into public.owners(party_id,is_active) values(owner_party,true);
  insert into public.payments(branch_id,party_id,payment_type,reason_id,payment_date,status)
  values(v_branch,owner_party,'OWNER_CONTRIBUTION',reason_id,now(),'DRAFT') returning id into pay_id;
  insert into public.payment_lines(payment_id,financial_account_id,currency_id,amount,direction,line_type,payment_method)
  values(pay_id,bank_id,base_currency,stage_amount,'IN','PAYMENT','BANK_TRANSFER');
  perform pg_temp.drawer_jwt(actor);
  set local role authenticated;
  perform public.post_payment(pay_id);
  reset role;
  actual_bank:=actual_bank + stage_amount;

  perform pg_temp.drawer_jwt(manager);
  set local role authenticated;
  if not exists(select 1 from public.financial_accounts where id=bank_id)
     or exists(select 1 from public.v_financial_account_balances where financial_account_id=bank_id)
     or exists(select 1 from public.financial_transactions where financial_account_id=bank_id) then
    raise exception 'Manager must retain account discovery without an aggregate or ledger read';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(viewer);
  set local role authenticated;
  select balance into strict viewer_balance from public.v_financial_account_balances where financial_account_id=bank_id;
  reset role;
  perform pg_temp.drawer_jwt(combined_viewer);
  set local role authenticated;
  if (select balance from public.v_financial_account_balances where financial_account_id=bank_id)
     is distinct from actual_bank then
    raise exception 'Combined manager and viewer permissions must retain actual balance';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  if exists(select 1 from public.v_financial_account_balances where financial_account_id=bank_id) then
    raise exception 'Out-of-branch viewer can see bank balances';
  end if;
  reset role;
  if viewer_balance is distinct from actual_bank then
    raise exception 'Expected scoped viewer actual nonzero balance';
  end if;
end $balance_roles$;
set local role anon;
do $anon$
begin
  begin
    perform 1 from public.v_financial_account_balances limit 1;
    raise exception 'Anonymous view access was accepted';
  exception when insufficient_privilege then null;
  end;
end $anon$;
reset role;
