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

do $n05$
declare
  inv_id bigint;
  line_id bigint;
  supplier bigint;
  ccy bigint;
  branch bigint;
  other_branch bigint;
  wh_id bigint;
  role_id bigint;
  no_cost_role bigint;
  creator uuid;
  coworker uuid;
  outsider uuid;
  no_cost uuid;
  request_one uuid:=gen_random_uuid();
  request_two uuid:=gen_random_uuid();
  incomplete uuid:=gen_random_uuid();
  h jsonb;
  items jsonb;
  first_save jsonb;
  second_save jsonb;
  first_id bigint;
  second_id bigint;
  tag text:='n05_'||left(replace(gen_random_uuid()::text,'-',''),16);
begin
  select p.id,i.id,p.supplier_id,p.currency_id,p.branch_id
  into strict inv_id,line_id,supplier,ccy,branch
  from public.purchase_invoices p join public.purchase_invoice_items i on i.purchase_invoice_id=p.id
  where p.doc_status='POSTED' and i.quantity-coalesce((
    select sum(x.quantity) from public.purchase_return_items x join public.purchase_returns r on r.id=x.purchase_return_id
    where r.status='POSTED' and x.purchase_invoice_item_id=i.id
  ),0)>=1 and exists(select 1 from public.warehouses w where w.branch_id=p.branch_id and w.is_active)
  order by p.id,i.id limit 1;
  select min(b.id) into other_branch from public.branches b where b.id<>branch;
  if other_branch is null then raise exception 'Fixture requires an outside branch'; end if;
  insert into public.warehouses(branch_id,code,name) values(branch,tag,tag) returning id into wh_id;
  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.roles(code,name) values(tag||'_no_cost',tag||'_no_cost') returning id into no_cost_role;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,p.id from public.permissions p where p.code in ('purchasing.view','purchasing.return','costs.view');
  insert into public.role_permissions(role_id,permission_id)
    select no_cost_role,p.id from public.permissions p where p.code='purchasing.return';
  creator:=pg_temp.drawer_actor(role_id,branch,null);
  coworker:=pg_temp.drawer_actor(role_id,branch,null);
  outsider:=pg_temp.drawer_actor(role_id,other_branch,null);
  no_cost:=pg_temp.drawer_actor(no_cost_role,branch,null);

  h:=jsonb_build_object('request_id',request_one,'purchase_invoice_id',inv_id,'warehouse_id',wh_id,
       'return_date',now(),'return_reason',tag,'settlement_method','SUPPLIER_CREDIT');
  items:=jsonb_build_array(jsonb_build_object('purchase_invoice_item_id',line_id,'quantity',1));
  perform pg_temp.drawer_jwt(creator);
  set local role authenticated;
  begin
    perform public.save_purchase_return_draft(null,h,items);
    raise exception using errcode='ZZ024',message='Discard first draft transaction';
  exception when sqlstate 'ZZ024' then null;
  end;
  if exists(select 1 from public.recover_purchase_return_drafts(branch,request_one))
     or exists(select 1 from public.purchase_returns r where r.draft_request_id=request_one) then
    raise exception 'Aborted draft save left a visible document or receipt';
  end if;
  first_save:=public.save_purchase_return_draft(null,h,items);
  first_id:=(first_save->>'id')::bigint;
  if public.save_purchase_return_draft(null,h,items) is distinct from first_save
     or public.save_purchase_return_draft(null,h||jsonb_build_object('return_reason',tag||'_ignored'),items) is distinct from first_save then
    raise exception 'Lost-reply replay did not preserve the current save contract';
  end if;
  second_save:=public.save_purchase_return_draft(null,h||jsonb_build_object('request_id',request_two),items);
  second_id:=(second_save->>'id')::bigint;
  insert into public.purchase_returns(draft_request_id,purchase_invoice_id,supplier_id,branch_id,warehouse_id,
    currency_id,return_date,return_reason,settlement_method)
  values(incomplete,inv_id,supplier,branch,wh_id,ccy,now(),tag,'SUPPLIER_CREDIT');
  if (select r.id from public.recover_purchase_return_drafts(branch,request_one) r) is distinct from first_id
     or (select r.id from public.recover_purchase_return_drafts(branch,null,null,1) r) is distinct from second_id
     or (select r.id from public.recover_purchase_return_drafts(branch,null,second_id,1) r) is distinct from first_id
     or exists (select 1 from public.recover_purchase_return_drafts(branch,incomplete))
     or exists (select 1 from public.recover_purchase_return_drafts(branch,gen_random_uuid()))
     or (select p.return_reason from public.purchase_returns p where p.id=first_id) is distinct from tag then
    raise exception 'Creator recovery, keyset page or original content mismatch';
  end if;
  begin
    perform 1 from public.recover_purchase_return_drafts(branch,null,null,101);
    raise exception 'Invalid page size was accepted';
  exception when sqlstate 'ERP22' then null;
  end;
  reset role;
  if (select count(*) from erp.purchase_return_recovery_receipts r where r.request_id=request_one)<>1 then
    raise exception 'Same UUID created more than one receipt';
  end if;

  perform pg_temp.drawer_jwt(coworker);
  set local role authenticated;
  if not exists (select 1 from public.purchase_returns r where r.id=first_id)
     or exists (select 1 from public.recover_purchase_return_drafts(branch,request_one))
     or exists (select 1 from public.recover_purchase_return_drafts(branch)) then
    raise exception 'Coworker did not retain ordinary read or obtained creator recovery';
  end if;
  reset role;
  perform pg_temp.drawer_jwt(outsider);
  set local role authenticated;
  begin
    perform 1 from public.recover_purchase_return_drafts(branch,request_one);
    raise exception 'Outside branch recovery was permitted';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  perform pg_temp.drawer_jwt(no_cost);
  set local role authenticated;
  begin
    perform 1 from public.recover_purchase_return_drafts(branch,request_one);
    raise exception 'Recovery without current costs permission was permitted';
  exception when sqlstate 'ERP16' then null;
  end;
  reset role;
  set local role anon;
  begin
    perform 1 from public.recover_purchase_return_drafts(branch,request_one);
    raise exception 'Anonymous recovery was permitted';
  exception when insufficient_privilege then null;
  end;
  reset role;
  update public.warehouses w set is_active=false where w.id=wh_id;
  perform pg_temp.drawer_jwt(creator);
  set local role authenticated;
  if exists (select 1 from public.recover_purchase_return_drafts(branch)) then
    raise exception 'Inactive warehouse was not removed from recovery';
  end if;
  reset role;
end $n05$;
select 'N05_CREATOR_BRANCH_RECOVERY_PASS' as outcome;
