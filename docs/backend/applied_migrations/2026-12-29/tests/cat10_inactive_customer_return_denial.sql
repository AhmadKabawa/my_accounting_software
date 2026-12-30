-- Authorized test only. Source sale stays read-only and all fixtures roll back.
begin;
set local statement_timeout='45s';
set local lock_timeout='4s';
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

do $inactive$
declare
  sale_id bigint;
  item_id bigint;
  wh_id bigint;
  branch bigint;
  r_id bigint;
  staff uuid;
  inactive_customer bigint;
  saved jsonb;
  req uuid:=gen_random_uuid();
  hint_text text;
  tag text:='cat_inactive_'||left(replace(gen_random_uuid()::text,'-',''),12);
begin
  select s.id,i.id,i.warehouse_id,s.branch_id into strict sale_id,item_id,wh_id,branch
  from public.sales s join public.sale_items i on i.sale_id=s.id
  join public.warehouses w on w.id=i.warehouse_id and w.is_active
  where s.doc_status='POSTED' and s.customer_id is null and w.branch_id=s.branch_id
    and i.quantity-coalesce((select sum(x.quantity) from public.sales_return_items x
      join public.sales_returns r on r.id=x.sales_return_id
      where x.sale_item_id=i.id and r.status='POSTED'),0)>=1
  order by s.id,i.id limit 1;

  insert into public.roles(code,name) values(tag,tag) returning id into r_id;
  insert into public.role_permissions(role_id,permission_id)
    select r_id,p.id from public.permissions p where p.code in
      ('sales.return','sales.return_assign_customer','parties.manage','parties.view');
  staff:=pg_temp.drawer_actor(r_id,branch,null);
  perform pg_temp.drawer_jwt(staff);
  set local role authenticated;
  saved:=public.save_party_role(null,jsonb_build_object('name',tag,'party_type','PERSON'),
    'CUSTOMER',null,jsonb_build_object('is_active',false),null);
  inactive_customer:=(saved->>'role_id')::bigint;
  begin
    perform public.create_and_post_sales_return(jsonb_build_object('request_id',req,'sale_id',sale_id,
      'warehouse_id',wh_id,'refund_method','CUSTOMER_CREDIT','customer_id',inactive_customer,
      'items',jsonb_build_array(jsonb_build_object('sale_item_id',item_id,'quantity',1,
        'condition','SELLABLE','reason',tag,'restock',true))));
    raise exception 'An inactive customer was unexpectedly assigned';
  exception when sqlstate 'ERP22' then
    get stacked diagnostics hint_text=pg_exception_hint;
    if hint_text is distinct from 'RETURN_CUSTOMER_INELIGIBLE' then raise; end if;
  end;
  reset role;
  if exists(select 1 from erp.sales_return_requests q where q.actor=staff and q.request_id=req)
     or exists(select 1 from public.sales_returns rr where rr.customer_id=inactive_customer) then
    raise exception 'Rejected inactive customer assignment left a return or receipt';
  end if;
end $inactive$;
select 'CAT10_INACTIVE_CUSTOMER_RETURN_DENIAL_PASS' as outcome;
rollback;
