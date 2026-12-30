-- Approved test project only. Supplier-credit return and all stock rows roll back.
begin;
set local lock_timeout='4s';
set local statement_timeout='35s';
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

do $return_guard$
declare
  v_branch bigint;
  wh bigint;
  supplier bigint;
  variant bigint;
  currency bigint:=erp.base_currency_id();
  role_id bigint;
  staff uuid;
  invoice bigint;
  invoice_line bigint;
  return_doc bigint;
  saved jsonb;
  quote jsonb;
  posted jsonb;
  tag text:='returnb71_'||left(replace(gen_random_uuid()::text,'-',''),14);
begin
  select w.branch_id,w.id into strict v_branch,wh from public.warehouses w
    where w.is_active and w.branch_id is not null order by w.id limit 1;
  select id into strict supplier from public.suppliers where is_active order by id limit 1;
  select v.id into strict variant from public.product_variants v join public.products p on p.id=v.product_id
    where v.is_active and p.status='published' order by v.id limit 1;
  insert into public.roles(code,name) values(tag,tag) returning id into role_id;
  insert into public.role_permissions(role_id,permission_id)
    select role_id,p.id from public.permissions p where p.code in
      ('purchasing.create','purchasing.post','purchasing.return','purchasing.view','costs.view','inventory.view');
  staff:=pg_temp.drawer_actor(role_id,v_branch,null);
  perform pg_temp.drawer_jwt(staff);
  set local role authenticated;
  insert into public.purchase_invoices(supplier_id,branch_id,currency_id,invoice_date,subtotal,discount,tax,total_amount)
    values(supplier,v_branch,currency,erp.local_date(),20,0,0,20) returning id into invoice;
  insert into public.purchase_invoice_items(purchase_invoice_id,variant_id,warehouse_id,quantity,unit_cost,discount,tax_amount,total_cost)
    values(invoice,variant,wh,2,10,0,0,0) returning id into invoice_line;
  perform public.post_purchase_invoice(invoice);
  saved:=public.save_purchase_return_draft(null,
    jsonb_build_object('request_id',gen_random_uuid(),'purchase_invoice_id',invoice,
      'warehouse_id',wh,'return_date',now(),'return_reason',tag,'settlement_method','SUPPLIER_CREDIT'),
    jsonb_build_array(jsonb_build_object('purchase_invoice_item_id',invoice_line,'quantity',1)));
  return_doc:=(saved->>'id')::bigint;
  update public.purchase_return_items set notes='Draft line' where purchase_return_id=return_doc;
  if not found then raise exception 'Scoped user could not edit the allowed draft line'; end if;
  quote:=public.purchase_return_quote(return_doc);
  posted:=public.post_purchase_return(return_doc);
  if (posted->>'total_credit')::numeric is distinct from (quote->>'total')::numeric then
    raise exception 'Posted return total differed from the server quote';
  end if;
  begin
    update public.purchase_return_items set notes='Rejected change' where purchase_return_id=return_doc;
    raise exception 'Posted purchase return line unexpectedly accepted an edit';
  exception when sqlstate 'ERP03' then null;
  end;
  reset role;
  if (select status from public.purchase_returns where id=return_doc) is distinct from 'POSTED'
     or (select notes from public.purchase_return_items where purchase_return_id=return_doc) is distinct from 'Draft line' then
    raise exception 'Posted return or original note state changed';
  end if;
end $return_guard$;
select 'B71_POSTED_PURCHASE_RETURN_LINE_PASS' as outcome;
rollback;
