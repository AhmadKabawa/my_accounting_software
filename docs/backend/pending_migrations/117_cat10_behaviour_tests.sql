-- CAT-10 behaviour tests for 95, 116, 117. TEST DATABASE ONLY. Everything is rolled back
-- (sequences still advance). The run ends with an intentional error: 'RESULTS {...}'.
-- Fixtures: admin/test users, product 246 (no policy yet), anonymous sale 155 (item 153), sale 22.
\if :cat10_disposable
\else
  \echo 'Set -v cat10_disposable=true only for a disposable database.'
  \quit
\endif
begin;
select set_config('cat10.fixture_admin', (:'cat10_admin_id'::uuid)::text, true);
select set_config('cat10.fixture_actor', (:'cat10_actor_id'::uuid)::text, true);
create function pg_temp.c(u uuid, q text) returns jsonb language plpgsql as $f$
declare r jsonb;
begin
  perform set_config('request.jwt.claims',json_build_object('sub',u,'role','authenticated')::text,true);
  set local role authenticated;
  execute q into r;
  reset role;
  return r;
exception when others then
  return jsonb_build_object('ERR',sqlerrm,'state',sqlstate);
end $f$;
create function pg_temp.g(codes text[]) returns void language plpgsql as $f$
begin
  perform set_config('request.jwt.claims',json_build_object('sub',current_setting('cat10.fixture_admin'),'role','authenticated')::text,true);
  delete from public.role_permissions where role_id=(select id from public.roles where code='TMP_CAT10');
  insert into public.role_permissions(role_id,permission_id) select r.id,p.id from public.roles r, public.permissions p where r.code='TMP_CAT10' and p.code=any(codes);
end $f$;

do $t$
declare
  a uuid:=current_setting('cat10.fixture_admin')::uuid;
  t uuid:=current_setting('cat10.fixture_actor')::uuid;
  v_role bigint; out jsonb:='{}'; r jsonb; r2 jsonb; req jsonb; n int; ret jsonb;
  s text:='select public.save_product_reorder_policy(%L::jsonb)';
  p text:='select public.create_and_post_sales_return(%L::jsonb)';
  x text:='select public.get_sale_return_context(155)->''customer_assignment''';
begin
  r:=pg_temp.c(a, format(s, jsonb_build_object('request_id',gen_random_uuid(),'product_id',246,'warehouses','[{"warehouse_id":1,"expected_revision":0}]'::jsonb,'overrides','[{"variant_id":238,"min_quantity":"7","reorder_quantity":"9"}]'::jsonb)));
  out:=out||jsonb_build_object('override_save',coalesce(r->'ERR',r->'affected_variant_count'));
  req:=jsonb_build_object('request_id',gen_random_uuid(),'product_id',246,'apply_to_all',true,
    'warehouses',(select jsonb_agg(jsonb_build_object('warehouse_id',i,'expected_revision',case when i=1 then 1 else 0 end) order by i) from unnest(array[1,2,3,5,6]) i),
    'default','{"min_quantity":"3","reorder_quantity":"5","unit_id":null}'::jsonb);
  r:=pg_temp.c(a, format(s,req));
  out:=out||jsonb_build_object('apply_all',coalesce(r->'ERR',r-'warehouses'),
    'defaults_wh',(select jsonb_agg(warehouse_id order by warehouse_id) from public.product_reorder_defaults where product_id=246),
    'override_kept',(select min_quantity from public.variant_reorder_levels where variant_id=238 and warehouse_id=1));
  r2:=pg_temp.c(a, format(s,req));
  out:=out||jsonb_build_object('replay_same',r2=r,
    'reused_id',pg_temp.c(a, format(s,jsonb_set(req,'{default,min_quantity}','"4"')))->'ERR',
    'stale_revision',pg_temp.c(a, format(s,jsonb_set(req,'{request_id}',to_jsonb(gen_random_uuid()))))->'ERR',
    'include_damaged',pg_temp.c(a, format(s,jsonb_build_object('request_id',gen_random_uuid(),'product_id',246,'apply_to_all',true,'warehouses',(select jsonb_agg(jsonb_build_object('warehouse_id',i,'expected_revision',0)) from unnest(array[1,2,3,4,5,6]) i),'default','null'::jsonb)))->'ERR');

  perform set_config('request.jwt.claims',json_build_object('sub',a)::text,true);
  insert into public.roles(code,name) values('TMP_CAT10','tmp cat10') returning id into v_role;
  delete from public.user_roles where user_id=t;
  insert into public.user_roles(user_id,role_id) values(t,v_role);
  delete from public.user_branch_access where user_id=t;
  insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(t,1,true,true),(t,2,true,false);

  perform pg_temp.g('{inventory.view}');
  r:=pg_temp.c(t,'select public.get_product_reorder_policy(''{"product_id":246}'')');
  out:=out||jsonb_build_object('viewer_get',coalesce(r->'ERR',(select jsonb_agg(jsonb_build_array(y->'id',y->'can_write')) from jsonb_array_elements(r->'warehouses') y)),
    'viewer_save',pg_temp.c(t, format(s,jsonb_set(req,'{request_id}',to_jsonb(gen_random_uuid()))))->'ERR');
  perform pg_temp.g('{inventory.view,catalog.manage}');
  out:=out||jsonb_build_object('readonly_wh_save',pg_temp.c(t, format(s,jsonb_build_object('request_id',gen_random_uuid(),'product_id',246,'warehouses','[{"warehouse_id":5,"expected_revision":1}]'::jsonb,'default','null'::jsonb)))->'ERR');
  r:=pg_temp.c(t, format(s,jsonb_build_object('request_id',gen_random_uuid(),'product_id',246,'apply_to_all',true,'warehouses','[{"warehouse_id":1,"expected_revision":2},{"warehouse_id":2,"expected_revision":1}]'::jsonb,'default','{"min_quantity":"2","reorder_quantity":"2","unit_id":null}'::jsonb)));
  out:=out||jsonb_build_object('writer_apply_all',coalesce(r->'ERR',r-'warehouses'),'wh5_min',(select min_quantity from public.product_reorder_defaults where product_id=246 and warehouse_id=5));

  r:=pg_temp.c(a,'select public.get_inventory_product_balances(''{"limit":2}'')');
  r2:=pg_temp.c(a,'select public.get_inventory_product_balances(''{"limit":2,"offset":2}'')');
  out:=out||jsonb_build_object('bal_count',coalesce(r->'ERR',r->'count'),'bal_exact',(select count(distinct product_id) from public.v_stock_available),
    'bal_page1',(select jsonb_agg(y->'product_id') from jsonb_array_elements(r->'rows') y),'bal_page2',(select jsonb_agg(y->'product_id') from jsonb_array_elements(r2->'rows') y));
  r:=pg_temp.c(t,'select public.get_inventory_product_balances(''{"warehouse_ids":[3]}'')');
  out:=out||jsonb_build_object('bal_hidden_central',coalesce(r->'ERR',r->'count'));

  perform pg_temp.g('{sales.return}');
  ret:=jsonb_build_object('request_id',gen_random_uuid(),'sale_id',155,'warehouse_id',1,'refund_method','CUSTOMER_CREDIT','customer_id',1,
    'items','[{"sale_item_id":153,"quantity":"1","condition":"SELLABLE","reason":"test","restock":true}]'::jsonb);
  out:=out||jsonb_build_object('bal_no_perm',pg_temp.c(t,'select public.get_inventory_product_balances()')->'ERR',
    'no_assign_ctx',pg_temp.c(t,x),'no_assign_post',pg_temp.c(t,format(p,ret))->'ERR');
  perform pg_temp.g('{sales.return,sales.return_assign_customer}');
  out:=out||jsonb_build_object('assign_only_ctx',pg_temp.c(t,x),'assign_only_post',pg_temp.c(t,format(p,ret))->'ERR');
  perform pg_temp.g('{sales.return,sales.return_assign_customer,parties.view}');
  out:=out||jsonb_build_object('search_only_ctx',pg_temp.c(t,x),'search_only_quickadd',pg_temp.c(t,'select public.quick_add_customer(''tmp'',''0999000111222'')')->'ERR');
  perform pg_temp.g('{sales.return,sales.return_assign_customer,parties.quick_add}');
  out:=out||jsonb_build_object('quick_only_ctx',pg_temp.c(t,x),'quick_only_add',pg_temp.c(t,'select public.quick_add_customer(''tmp'',''0999000111333'')'));

  begin
    perform set_config('request.jwt.claims',json_build_object('sub',a)::text,true);
    perform set_config('erp.system_post','on',true);
    update public.payment_allocations set settled_amount=10 where sale_id=155;
    perform set_config('erp.system_post','',true);
    r:=pg_temp.c(a,format(p,ret));
    raise exception using errcode='P9999', message=coalesce(r->>'ERR','ACCEPTED');
  exception when others then out:=out||jsonb_build_object('over_paid',sqlerrm);
  end;

  select count(*) into n from public.sales_returns;
  r:=pg_temp.c(a,format(p,ret));
  r2:=pg_temp.c(a,format(p,ret));
  out:=out||jsonb_build_object('return_ok',r,'return_replay_same',r=r2,
    'returns_added',(select count(*)-n from public.sales_returns),
    'sale_customer_after',(select coalesce(customer_id::text,'null') from public.sales where id=155),
    'other_customer_same_id',pg_temp.c(a,format(p,jsonb_set(ret,'{customer_id}','2')))->'ERR',
    'fixed_customer',pg_temp.c(a,format(p,jsonb_build_object('request_id',gen_random_uuid(),'sale_id',22,'warehouse_id',1,'refund_method','CUSTOMER_CREDIT','customer_id',2,'items','[{"sale_item_id":27,"quantity":"1","condition":"SELLABLE","reason":"test","restock":true}]'::jsonb)))->'ERR');
  raise exception 'RESULTS %', out;
end $t$;
rollback;
