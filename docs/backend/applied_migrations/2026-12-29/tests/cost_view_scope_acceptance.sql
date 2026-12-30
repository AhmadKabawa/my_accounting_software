-- Approved Supabase test project only. All fixture rows roll back.
-- Use actual database roles and grants with simulated JWT claims, not HTTP.
begin;
set local lock_timeout = '3s';
set local statement_timeout = '25s';

do $setup$
declare
  tag text := 'ct' || left(replace(gen_random_uuid()::text,'-',''),16);
  a bigint;
  b bigint;
  warehouse_from bigint;
  warehouse_to bigint;
  variant bigint;
  transfer bigint;
  transfer_item bigint;
  actor uuid;
  party bigint;
  employee bigint;
  role_id bigint;
  cost_permission bigint;
  branch bigint;
  idx int;
  samples jsonb;
  actors jsonb := '[]';
begin
  select min(s.branch_id) into strict a
    from public.sales s join public.sale_items i on i.sale_id=s.id;
  select min(p.branch_id) into strict b
    from public.purchase_invoices p join public.purchase_invoice_items i on i.purchase_invoice_id=p.id;
  if a is null or b is null then raise exception 'Sales and purchase fixture rows are required'; end if;
  if a=b then
    select min(w.branch_id) into b from public.warehouses w
    join public.stock_movements s on s.warehouse_id=w.id where w.branch_id<>a;
  end if;
  if b is null or b=a then raise exception 'A second test branch with stock is required'; end if;

  select min(id) into variant from public.product_variants;
  insert into public.warehouses(branch_id, code, name)
    values(a,tag||'F',tag||'F') returning id into warehouse_from;
  insert into public.warehouses(branch_id, code, name)
    values(a,tag||'T',tag||'T') returning id into warehouse_to;
  insert into public.stock_transfers(transfer_number,from_warehouse_id,to_warehouse_id)
    values(tag,warehouse_from,warehouse_to) returning id into transfer;
  insert into public.stock_transfer_items(stock_transfer_id,variant_id,quantity_requested)
    values(transfer,variant,1) returning id into transfer_item;

  select jsonb_agg(to_jsonb(sample)) into samples from (
    select 'v_sale_items_costs' as view_name,'id' as key_name,i.id,s.branch_id
      from public.sale_items i join public.sales s on s.id=i.sale_id
      where i.id=(select min(i2.id) from public.sale_items i2 join public.sales s2 on s2.id=i2.sale_id where s2.branch_id=a)
    union all
    select 'v_purchase_items_costs','id',i.id,p.branch_id
      from public.purchase_invoice_items i join public.purchase_invoices p on p.id=i.purchase_invoice_id
      where i.id=(select min(i2.id) from public.purchase_invoice_items i2 join public.purchase_invoices p2 on p2.id=i2.purchase_invoice_id where p2.branch_id in(a,b))
    union all
    select 'v_stock_movements_costs','id',m.id,w.branch_id
      from public.stock_movements m join public.warehouses w on w.id=m.warehouse_id
      where m.id=(select min(m2.id) from public.stock_movements m2 join public.warehouses w2 on w2.id=m2.warehouse_id where w2.branch_id in(a,b))
    union all select 'v_transfer_costs','transfer_item_id',transfer_item,a
  ) sample;
  if jsonb_array_length(samples) is distinct from 4 then raise exception 'Missing a positive-control sample'; end if;
  select id into strict cost_permission from public.permissions where code='costs.view';

  for idx in 1..4 loop
    branch := case when idx<=2 then a else b end;
    actor := gen_random_uuid();
    insert into public.roles(code,name) values(tag||idx,tag||idx) returning id into role_id;
    if idx%2=1 then
      insert into public.role_permissions(role_id,permission_id) values(role_id,cost_permission);
    end if;
    insert into auth.users(id,email,aud,role)
      values(actor,tag||idx||'@example.invalid','authenticated','authenticated');
    insert into public.parties(party_type,name) values('PERSON',tag||idx) returning id into party;
    insert into public.employees(party_id,branch_id,employee_code) values(party,branch,tag||idx) returning id into employee;
    insert into public.users(id,employee_id,username,email)
      values(actor,employee,tag||idx,tag||idx||'@example.invalid');
    insert into public.user_roles(user_id,role_id) values(actor,role_id);
    insert into public.user_branch_access(user_id,branch_id,can_view,can_operate)
      values(actor,branch,true,false);
    actors := actors || jsonb_build_array(jsonb_build_object('id',actor,'branch_id',branch,'costs',idx%2=1));
  end loop;
  perform set_config('closeout.cost_samples',samples::text,true);
  perform set_config('closeout.cost_actors',actors::text,true);
end $setup$;

set local role authenticated;
do $verify$
declare
  actor jsonb;
  sample jsonb;
  observed boolean;
  expected boolean;
  assertion_count int := 0;
begin
  for actor in select * from jsonb_array_elements(current_setting('closeout.cost_actors')::jsonb) loop
    perform set_config('request.jwt.claim.sub',actor->>'id',true);
    perform set_config('request.jwt.claims',jsonb_build_object('sub',actor->>'id','role','authenticated')::text,true);
    if erp.has_permission('costs.view') is distinct from (actor->>'costs')::boolean then
      raise exception 'Test actor has unexpected permission';
    end if;
    for sample in select * from jsonb_array_elements(current_setting('closeout.cost_samples')::jsonb) loop
      execute format('select exists(select 1 from public.%I where %I=$1)',sample->>'view_name',sample->>'key_name')
        into observed using (sample->>'id')::bigint;
      expected := (actor->>'costs')::boolean and actor->>'branch_id'=sample->>'branch_id';
      if observed is distinct from expected then
        raise exception 'Cost view scope assertion failed for %',sample->>'view_name';
      end if;
      assertion_count := assertion_count + 1;
    end loop;
  end loop;
  if assertion_count <> 16 then raise exception 'Incomplete cost view fixture coverage'; end if;
end $verify$;
rollback;
select '16 cost view assertions passed; test rows rolled back' as result;
