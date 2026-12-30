-- Run after the candidate in an outer transaction ending in ROLLBACK.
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

do $transfer$
declare
  v_branch bigint;
  outside_branch bigint;
  from_account bigint;
  to_account bigint;
  manager_role bigint;
  viewer_role bigint;
  creator uuid;
  colleague uuid;
  outside_actor uuid;
  viewer uuid;
  key uuid:=gen_random_uuid();
  bad_key uuid:=gen_random_uuid();
  tombstone uuid:=gen_random_uuid();
  t timestamptz:=now();
  first_save jsonb;
  replay jsonb;
  transfer bigint;
  detail_text text;
  tag text:='t125_'||left(replace(gen_random_uuid()::text,'-',''),16);
begin
  select p.branch_id,c.account_id,b.account_id into strict v_branch,from_account,to_account
    from public.pos_terminals p cross join lateral erp.pos_tender_accounts(p.id) c
    cross join lateral erp.pos_tender_accounts(p.id) b
    join public.financial_accounts f on f.id=b.account_id
    where p.is_active and c.account_type='CASH' and b.account_type='BANK'
      and c.currency_id=b.currency_id and f.branch_id=p.branch_id
    order by p.id limit 1;
  select min(id) into outside_branch from public.branches where id<>v_branch;
  if outside_branch is null then raise exception 'An outside branch is required'; end if;
  insert into public.roles(code,name) values(tag,tag) returning id into manager_role;
  insert into public.roles(code,name) values(tag||'_view',tag||'_view') returning id into viewer_role;
  insert into public.role_permissions(role_id,permission_id) select manager_role,id from public.permissions where code='finance.manage';
  insert into public.role_permissions(role_id,permission_id) select viewer_role,id from public.permissions where code='finance.view';
  creator:=pg_temp.drawer_actor(manager_role,v_branch,null);
  colleague:=pg_temp.drawer_actor(manager_role,v_branch,null);
  outside_actor:=pg_temp.drawer_actor(manager_role,outside_branch,null);
  viewer:=pg_temp.drawer_actor(viewer_role,v_branch,null);

  perform pg_temp.drawer_jwt(creator);
  set local role authenticated;
  if public.get_money_transfer_draft_receipt(key) is not null then raise exception 'Unknown key has a receipt'; end if;
  begin
    perform public.save_money_transfer_draft(key,from_account,to_account,4,4,t,null,'  synthetic  ');
    raise exception using errcode='ZZ025',message='Discard first transfer transaction';
  exception when sqlstate 'ZZ025' then null;
  end;
  if public.get_money_transfer_draft_receipt(key) is not null
     or exists(select 1 from public.money_transfers m where m.created_by=creator) then
    raise exception 'Aborted first save left a visible draft or receipt';
  end if;
  first_save:=public.save_money_transfer_draft(key,from_account,to_account,4,4,t,null,'  synthetic  ');
  transfer:=(first_save->>'transfer_id')::bigint;
  replay:=public.get_money_transfer_draft_receipt(key);
  if replay is distinct from public.save_money_transfer_draft(key,from_account,to_account,4.00,4.0,t,null,'synthetic')
     or (replay->>'transfer_id')::bigint is distinct from transfer
     or (replay->>'replayed')::boolean is distinct from true
     or first_save->>'status' is distinct from 'DRAFT'
     or (first_save->>'replayed')::boolean is distinct from false then
    raise exception 'Original draft and receipt replay differ';
  end if;
  begin
    perform public.save_money_transfer_draft(key,from_account,to_account,5,5,t,null,'synthetic');
    raise exception 'Changed amount replay was accepted';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail_text=pg_exception_detail;
    if detail_text is distinct from 'TRANSFER_REQUEST_CONFLICT' then raise; end if;
  end;
  begin
    perform public.save_money_transfer_draft(bad_key,from_account,to_account,4,5,t);
    raise exception using errcode='ZZ001',message='Same-currency mismatched amounts were accepted';
  exception when sqlstate 'ERP15' then null;
  end;
  reset role;
  if (select count(*) from erp.money_transfer_draft_requests q where q.actor_id=creator and q.request_id=key)<>1
     or exists(select 1 from erp.money_transfer_draft_requests q where q.actor_id=creator and q.request_id=bad_key)
     or (select count(*) from public.money_transfers m where m.created_by=creator)<>1
     or exists(select 1 from public.financial_transactions f where f.source_money_transfer_id=transfer)
     or (select from_amount from public.money_transfers where id=transfer) is distinct from 4 then
    raise exception 'Replay, validation or draft operation left incorrect state';
  end if;
  insert into erp.money_transfer_draft_requests(actor_id,request_id,request,transfer_id,transfer_uuid)
  values(creator,tombstone,'{}',-125,gen_random_uuid());
  set local role authenticated;
  begin
    perform public.get_money_transfer_draft_receipt(tombstone);
    raise exception 'An unavailable transfer receipt was returned';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics detail_text=pg_exception_detail;
    if detail_text is distinct from 'TRANSFER_REQUEST_UNAVAILABLE' then raise; end if;
  end;
  reset role;

  perform pg_temp.drawer_jwt(colleague);
  set local role authenticated;
  if public.get_money_transfer_draft_receipt(key) is not null then raise exception 'Colleague recovered a different actor receipt'; end if;
  reset role;
  perform pg_temp.drawer_jwt(outside_actor);
  set local role authenticated;
  begin
    perform public.save_money_transfer_draft(key,from_account,to_account,4,4,t);
    raise exception 'Outside branch could create the transfer';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(viewer);
  set local role authenticated;
  begin
    perform public.get_money_transfer_draft_receipt(key);
    raise exception 'View-only actor obtained receipt access';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
end $transfer$;
select 'TRANSFER_DRAFT_DURABLE_RECEIPT_PASS' as outcome;
