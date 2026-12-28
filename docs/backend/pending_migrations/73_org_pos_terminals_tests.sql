-- Run only against an approved target after installing 73 in the test transaction.
begin;
set local lock_timeout='4s';
set local statement_timeout='45s';

create function pg_temp.org_pos_test_actor(p_branch bigint,p_role bigint) returns uuid
language plpgsql as $$
declare uid uuid:=gen_random_uuid(); party_key bigint; employee_key bigint;
  tag text:='org-pos-test-'||uid;
begin
  insert into auth.users(id,email,aud,role) values(uid,tag||'@example.invalid','authenticated','authenticated');
  insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_key;
  insert into public.employees(party_id,branch_id) values(party_key,p_branch) returning id into employee_key;
  insert into public.users(id,employee_id,username,email)
    values(uid,employee_key,'t73_'||replace(uid::text,'-',''),tag||'@example.invalid');
  insert into public.user_roles(user_id,role_id) values(uid,p_role);
  if p_branch is not null then
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
      values(uid,p_branch,true,true);
  end if;
  return uid;
end $$;

create function pg_temp.org_pos_test_jwt(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claim.sub',p_uid::text,true),
    set_config('request.jwt.claims',jsonb_build_object('sub',p_uid,'role','authenticated')::text,true)
$$;

do $test$
declare
  fixture public.pos_terminals;
  manager_role bigint;
  cashier_role bigint;
  manager uuid;
  cashier uuid;
  other_cashier uuid;
  outside_manager uuid;
  no_account_party bigint;
  no_account_employee bigint;
  request uuid:=gen_random_uuid();
  code text:='T73_'||left(replace(request::text,'-',''),24);
  point bigint;
  second_point bigint;
  opening jsonb;
  shift bigint;
  attempt uuid:=gen_random_uuid();
  counts jsonb;
  counted jsonb;
  roster jsonb;
  details text;
begin
  select t.* into strict fixture from public.pos_terminals t
    join public.branches b on b.id=t.branch_id and b.is_active
    join public.warehouses w on w.id=t.default_warehouse_id and w.is_active and w.is_sellable and w.branch_id=t.branch_id
    where t.is_active and exists(select 1 from erp.pos_tender_accounts(t.id) a where a.account_type='CASH')
    order by t.id limit 1;
  insert into public.roles(code,name) values(code||'_M','ORG POS test manager') returning id into manager_role;
  insert into public.roles(code,name) values(code||'_C','ORG POS test cashier') returning id into cashier_role;
  insert into public.role_permissions(role_id,permission_id)
    select manager_role,p.id from public.permissions p where p.code='pos.manage';
  insert into public.role_permissions(role_id,permission_id)
    select cashier_role,p.id from public.permissions p where p.code in ('pos.session','reconcile.cash');

  manager:=pg_temp.org_pos_test_actor(fixture.branch_id,manager_role);
  outside_manager:=pg_temp.org_pos_test_actor(null,manager_role);
  cashier:=pg_temp.org_pos_test_actor(fixture.branch_id,cashier_role);
  other_cashier:=pg_temp.org_pos_test_actor(fixture.branch_id,cashier_role);
  insert into public.parties(party_type,name) values('PERSON',code||' no account') returning id into no_account_party;
  insert into public.employees(party_id,branch_id)
    values(no_account_party,fixture.branch_id) returning id into no_account_employee;

  if has_function_privilege('anon','public.org_pos_cashiers(bigint,bigint,text,text,text,boolean,integer,integer)','EXECUTE') then
    raise exception 'Anonymous cashier directory grant';
  end if;

  perform pg_temp.org_pos_test_jwt(outside_manager);
  set local role authenticated;
  begin
    perform public.org_pos_cashiers(fixture.branch_id,null,'',null,'employeeName',false,25,0);
    raise exception 'Out-of-scope directory read succeeded';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;

  perform pg_temp.org_pos_test_jwt(manager);
  set local role authenticated;
  if exists(select 1 from public.users u where u.id=cashier) then
    raise exception 'POS manager unexpectedly received general user table access';
  end if;
  point:=public.org_pos_save_terminal(fixture.branch_id,null,request,'ORG POS test',code,
    fixture.cashbox_id,fixture.default_warehouse_id,null,cashier);
  if point is distinct from public.org_pos_save_terminal(fixture.branch_id,null,request,'ORG POS test',code,
    fixture.cashbox_id,fixture.default_warehouse_id,null,cashier) then
    raise exception 'Repeated request did not return the same terminal';
  end if;
  second_point:=public.org_pos_save_terminal(fixture.branch_id,null,gen_random_uuid(),'ORG POS second',code||'_2',
    fixture.cashbox_id,fixture.default_warehouse_id,null,null);
  perform public.org_pos_set_assignment(fixture.branch_id,point,cashier,'default');
  perform public.org_pos_set_assignment(fixture.branch_id,second_point,cashier,'assign');
  perform public.org_pos_set_assignment(fixture.branch_id,second_point,cashier,'default');
  if not exists(select 1 from public.user_pos_terminals a where a.user_id=cashier and a.pos_terminal_id=second_point and a.is_default)
     or exists(select 1 from public.user_pos_terminals a where a.user_id=cashier and a.pos_terminal_id=point and a.is_default) then
    raise exception 'Default was not switched atomically';
  end if;
  perform public.org_pos_set_assignment(fixture.branch_id,point,other_cashier,'assign');

  roster:=public.org_pos_cashiers(fixture.branch_id,point,code||' no account','noAccount','employeeName',false,25,0);
  if jsonb_array_length(roster->'items')<>1
     or (roster#>>'{items,0,employee_id}')::bigint<>no_account_employee
     or roster#>'{items,0,user_id}' is distinct from 'null'::jsonb
     or (roster#>>'{items,0,can_assign}')::boolean then
    raise exception 'Employee without an account was missing or assignable';
  end if;
  begin
    perform public.org_pos_set_assignment(fixture.branch_id,point,manager,'assign');
    raise exception 'Manager self-assignment succeeded';
  exception when sqlstate 'ERP16' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'ORG_POS_SELF' then raise; end if;
  end;
  begin
    perform public.org_pos_save_terminal(fixture.branch_id,point,null,'ORG POS test',code,
      fixture.cashbox_id,-1,null,null);
    raise exception 'Invalid warehouse was accepted';
  exception when sqlstate 'ERP11' then null;
  end;
  reset role;

  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'amount','0'))
    into opening from erp.pos_tender_accounts(point) a where a.account_type='CASH';
  perform pg_temp.org_pos_test_jwt(cashier);
  set local role authenticated;
  if not exists(select 1 from jsonb_array_elements(public.get_my_access()->'pos_terminals') a
      where (a->>'pos_terminal_id')::bigint=point) then
    raise exception 'Assigned terminal was missing from cashier access';
  end if;
  begin
    perform public.org_pos_cashiers(fixture.branch_id,point,'',null,'employeeName',false,25,0);
    raise exception 'Cashier could enumerate the organization roster';
  exception when sqlstate 'ERP16' then null;
  end;
  shift:=(public.pos_open_shift(gen_random_uuid(),point,opening)->>'session_id')::bigint;
  if (public.pos_shift_summary(shift)->>'count_recorded')::boolean is distinct from false then
    raise exception 'Shift did not begin blind';
  end if;
  reset role;

  perform pg_temp.org_pos_test_jwt(manager);
  set local role authenticated;
  begin
    perform public.org_pos_set_terminal_status(fixture.branch_id,point,false);
    raise exception 'Disabled an open-shift terminal';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'ORG_POS_OPEN_SHIFT' then raise; end if;
  end;
  begin
    delete from public.user_pos_terminals where user_id=cashier and pos_terminal_id=point;
    raise exception 'Direct DML revoked an open-shift assignment';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics details=pg_exception_detail;
    if details is distinct from 'ORG_POS_OPEN_SHIFT' then raise; end if;
  end;
  perform public.org_pos_set_assignment(fixture.branch_id,point,other_cashier,'remove');
  reset role;

  select jsonb_agg(jsonb_build_object('currency_id',a.currency_id,'counted_amount','0'))
    into counts from erp.pos_cash_accounts_to_count(shift,point) a;
  perform pg_temp.org_pos_test_jwt(cashier);
  set local role authenticated;
  counted:=public.pos_expected_cash(shift,counts,attempt);
  perform public.pos_close_shift(shift,counted,attempt);
  reset role;

  perform pg_temp.org_pos_test_jwt(manager);
  set local role authenticated;
  perform public.org_pos_set_terminal_status(fixture.branch_id,point,false);
  if not exists(select 1 from public.user_pos_terminals a where a.user_id=cashier and a.pos_terminal_id=point) then
    raise exception 'Disabling lost the assignment';
  end if;
  perform public.org_pos_set_assignment(fixture.branch_id,point,cashier,'remove');
  reset role;

  perform pg_temp.org_pos_test_jwt(cashier);
  set local role authenticated;
  begin
    perform public.pos_open_shift(gen_random_uuid(),point,opening);
    raise exception 'A disabled and unassigned terminal opened';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end
$test$;

rollback;

select 'ORG-02 regression passed; fixtures rolled back' as result;
