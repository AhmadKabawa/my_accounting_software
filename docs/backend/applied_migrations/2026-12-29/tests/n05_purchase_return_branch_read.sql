-- Simulated claims against the deployed test schema, all fixtures rolled back.
begin;
set local lock_timeout = '4s';
set local statement_timeout = '35s';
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

do $return_scope$
declare
  inv public.purchase_invoices%rowtype;
  wh_id bigint;
  other_branch bigint;
  role_id bigint;
  creator uuid;
  coworker uuid;
  outsider uuid;
  request_key uuid:=gen_random_uuid();
  return_id bigint;
  tag text:='ret_scope_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select p.* into strict inv from public.purchase_invoices p
  where p.doc_status='POSTED'
    and exists(select 1 from public.warehouses w where w.is_active and w.branch_id=p.branch_id)
  order by p.id limit 1;
  select min(id) into wh_id from public.warehouses where is_active and branch_id=inv.branch_id;
  select min(id) into other_branch from public.branches where id<>inv.branch_id;
  if wh_id is null or other_branch is null then raise exception 'Branch warehouse and outside branch required'; end if;

  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,id from public.permissions where code in ('purchasing.return','costs.view');
  creator:=pg_temp.drawer_actor(role_id,inv.branch_id,null);
  coworker:=pg_temp.drawer_actor(role_id,inv.branch_id,null);
  outsider:=pg_temp.drawer_actor(role_id,other_branch,null);
  perform pg_temp.drawer_jwt(creator);
  set local role authenticated;
  insert into public.purchase_returns(draft_request_id,purchase_invoice_id,supplier_id,
    branch_id,warehouse_id,currency_id,return_date,return_reason,settlement_method)
  values(request_key,inv.id,inv.supplier_id,inv.branch_id,wh_id,inv.currency_id,now(),tag,'SUPPLIER_CREDIT')
  returning id into return_id;
  if not exists(select 1 from public.purchase_returns r where r.id=return_id and r.created_by=creator) then
    raise exception 'Creator could not see the synthetic scoped draft';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  if not exists(select 1 from public.purchase_returns r where r.id=return_id and r.status='DRAFT') then
    raise exception 'Expected the current document read contract to be shared by branch';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  if exists(select 1 from public.purchase_returns r where r.id=return_id) then
    raise exception 'Out-of-branch actor can see the synthetic draft';
  end if;
  reset role;
end $return_scope$;
select 'PURCHASE_RETURN_SHARED_BRANCH_RLS_PASS' as outcome;
rollback;
