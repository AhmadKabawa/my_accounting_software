begin;
set local lock_timeout='5s';
do $tests$
declare admin uuid;tag text:='T111_'||left(gen_random_uuid()::text,10); mode text;uid uuid;roles_id bigint; emp bigint; party bigint; sale_post uuid; reader uuid;
 stock_id bigint; j bigint; remote_j bigint; response jsonb; refs bigint[]; lines jsonb; amount numeric;
begin
 select u.id into strict admin from public.users u join public.user_roles ur on ur.user_id=u.id join public.roles r on r.id=ur.role_id
 where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 for mode in select unnest(array['post_only','read_stock']) loop
   uid:=gen_random_uuid(); tag:='T111_'||left(replace(uid::text,'-',''),10);
   insert into public.roles(code,name) values(tag,tag) returning id into roles_id;
   insert into public.role_permissions(role_id,permission_id)
     select roles_id,id from public.permissions where (mode='post_only' and code='accounting.post')
       or (mode='read_stock' and code in ('accounting.view','inventory.view'));
   insert into auth.users(id,email,aud,role) values(uid,lower(tag)||'@example.invalid','authenticated','authenticated');
   insert into public.parties(party_type,name) values('PERSON',tag) returning id into party;
   insert into public.employees(party_id,branch_id,employee_code) values(party,1,tag) returning id into emp;
   insert into public.users(id,employee_id,username,email) values(uid,emp,tag,lower(tag)||'@example.invalid');
   insert into public.user_roles(user_id,role_id) values(uid,roles_id);
   insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(uid,1,true,true);
   if mode='post_only' then sale_post:=uid;else reader:=uid;end if;
 end loop;
 select quantity_on_hand into strict amount from public.inventory_balances where variant_id=5 and warehouse_id=1;
 response:=public.save_stock_adjustment(null,jsonb_build_object('uuid',gen_random_uuid(),'warehouse_id',1,'adjustment_date',now(),'reason','COUNT_CORRECTION'),
 jsonb_build_array(jsonb_build_object('variant_id',5,'counted_quantity',amount+1)),null);
 stock_id:=(response->>'id')::bigint;
 select array_agg(id order by id) into refs from (select id from public.gl_accounts where is_active and is_postable order by id limit 2)a;
 lines:=jsonb_build_array(jsonb_build_object('acct',refs[1],'d',12.5),jsonb_build_object('acct',refs[2],'c',12.5));
 j:=erp.post_journal(erp.local_date(),1,'T111 test projection','STOCK_ADJ',stock_id,lines);
 remote_j:=erp.post_journal(erp.local_date(),2,'T111 out of scope',null,null,lines);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',sale_post,'role','authenticated')::text,true);
 set local role authenticated;
 response:=public.get_journal_detail(j);
 assert response#>>'{journal,status}'='POSTED';
 assert (response#>>'{totals,line_count}')::int=2 and (response#>>'{totals,debit_base}')::numeric=12.5 and (response#>>'{totals,credit_base}')::numeric=12.5;
 assert response#>'{lines,0,account}'='null'::jsonb and response->'source'='null'::jsonb;
 assert public.get_journal_detail(remote_j) is null;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',reader,'role','authenticated')::text,true);
 response:=public.get_journal_detail(j);
 assert response#>>'{lines,0,account,name}' is not null;
 assert response#>>'{source,type}'='STOCK_ADJ';
 assert (response#>>'{source,warehouses,0,id}')::bigint=1;
 assert not has_function_privilege('anon','public.get_journal_detail(bigint)','execute');
 reset role;
end $tests$;
select 'ACC-02 Journal snapshot, hidden account, scoped source and totals passed' result;
rollback;