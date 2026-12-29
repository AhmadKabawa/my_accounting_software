-- Run only on mgtkjmkaydqrugvhplci after migration 93. All SQL writes rolled back.
begin;
set local lock_timeout='4s';set local statement_timeout='60s';
-- Actor setup only (database admin); all product operations use MANAGER/authenticated.
do $actor$
declare uid uuid := gen_random_uuid(); tag text := 't93_'||left(replace(uid::text,'-',''),10); party_id bigint; emp bigint; r bigint; b bigint;
begin
 perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 select id into strict r from public.roles where code='MANAGER' and is_active;
 select id into b from public.branches where is_active order by id limit 1;
 insert into auth.users(id,email,aud,role) values(uid,tag||'@example.invalid','authenticated','authenticated');
 insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_id;
 insert into public.employees(party_id,branch_id,employee_code) values(party_id,b,tag) returning id into emp;
 insert into public.users(id,employee_id,username,email) values(uid,emp,tag,tag||'@example.invalid');
 insert into public.user_roles(user_id,role_id) values(uid,r);
 if b is not null then
   insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(uid,b,true,true);
 end if;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
 perform set_config('b61.tag',tag,true);
end $actor$;
set local role authenticated;
do $test$
declare
 tag text:=current_setting('b61.tag');
 plain_a bigint; plain_b bigint; required_type bigint; a bigint;
 p_variant bigint; p_attr bigint; p_empty bigint; p_pub bigint; p_draft bigint; p_value bigint; p_opt bigint; opt_set bigint; opt bigint;
 d text;
begin
 assert auth.uid() is not null and erp.has_permission('catalog.manage') and not erp.is_super_admin(),'test actor must be non-superadmin catalog manager';
 assert not has_function_privilege('anon','erp.product_publish_guard()','execute');
 assert has_function_privilege('authenticated','public.product_missing_required(bigint)','execute');
 assert not has_function_privilege('anon','erp.product_missing_required_for_type(bigint,bigint)','execute');
 assert not has_function_privilege('authenticated','erp.product_missing_required_for_type(bigint,bigint)','execute');
 insert into public.product_types(name,code) values(tag||' A',tag||'a') returning id into plain_a;
 insert into public.product_types(name,code) values(tag||' B',tag||'b') returning id into plain_b;
 insert into public.product_types(name,code) values(tag||' C',tag||'c') returning id into required_type;
 insert into public.attributes(name,code,data_type) values(tag||' attr',tag||'attr','text') returning id into a;
 insert into public.product_type_attributes(product_type_id,attribute_id,is_required) values(plain_a,a,false),(required_type,a,true);
 insert into public.products(name,slug,product_type_id) values(tag||' variant',tag||'-v',plain_a) returning id into p_variant;
 insert into public.product_variants(product_id,sku,variant_name) values(p_variant,tag||'-sku',tag||' variant');
 begin
   update public.products set product_type_id=plain_b where id=p_variant;
   raise exception 'variant lock missing';
 exception when sqlstate 'ERP28' then get stacked diagnostics d=pg_exception_detail; assert d='PRODUCT_TYPE_LOCKED'; end;
 assert (select product_type_id from public.products where id=p_variant)=plain_a;
 insert into public.products(name,slug,product_type_id) values(tag||' attribute',tag||'-a',plain_a) returning id into p_attr;
 insert into public.product_attribute_values(product_id,attribute_id,value_text) values(p_attr,a,'x');
 begin
   update public.products set product_type_id=plain_b where id=p_attr;
   raise exception 'attribute lock missing';
 exception when sqlstate 'ERP28' then get stacked diagnostics d=pg_exception_detail; assert d='PRODUCT_TYPE_LOCKED'; end;
 assert (select product_type_id from public.products where id=p_attr)=plain_a;
 insert into public.products(name,slug,product_type_id) values(tag||' empty',tag||'-e',plain_a) returning id into p_empty;
 update public.products set product_type_id=required_type where id=p_empty;
 assert (select product_type_id from public.products where id=p_empty)=required_type;
 assert exists(select 1 from public.product_missing_required(p_empty) where item_id=a);
 begin
   update public.products set status='published' where id=p_empty;
   raise exception 'missing required publish admitted';
 exception when sqlstate 'ERP28' then get stacked diagnostics d=pg_exception_detail; assert d='REQUIRED_ATTRIBUTES_MISSING'; end;
 insert into public.products(name,slug,product_type_id) values(tag||' published',tag||'-p',plain_a) returning id into p_pub;
 update public.products set status='published' where id=p_pub;
 begin
   update public.products set product_type_id=required_type where id=p_pub;
   raise exception 'published changed to incomplete type';
 exception when sqlstate 'ERP28' then get stacked diagnostics d=pg_exception_detail; assert d='REQUIRED_ATTRIBUTES_MISSING'; end;
 assert (select product_type_id from public.products where id=p_pub)=plain_a;
 update public.products set product_type_id=plain_b where id=p_pub;
 assert (select product_type_id from public.products where id=p_pub)=plain_b;
 insert into public.products(name,slug,product_type_id) values(tag||' draft',tag||'-d',plain_a) returning id into p_draft;
 update public.products set product_type_id=plain_b where id=p_draft;
 assert (select product_type_id from public.products where id=p_draft)=plain_b;
 -- Option value is also a type lock; a required option set is checked against the new type.
 insert into public.option_sets(name,code) values(tag||' option set',tag||'opt') returning id into opt_set;
 insert into public.options(option_set_id,name,code) values(opt_set,tag||' option',tag||'opt1') returning id into opt;
 insert into public.product_type_option_sets(product_type_id,option_set_id,is_required) values(plain_a,opt_set,false);
 insert into public.products(name,slug,product_type_id) values(tag||' options',tag||'-o',plain_a) returning id into p_opt;
 insert into public.product_option_values(product_id,option_set_id,option_id) values(p_opt,opt_set,opt);
 begin
   update public.products set product_type_id=plain_b where id=p_opt;
   raise exception 'option lock missing';
 exception when sqlstate 'ERP28' then get stacked diagnostics d=pg_exception_detail; assert d='PRODUCT_TYPE_LOCKED'; end;
 assert (select product_type_id from public.products where id=p_opt)=plain_a;
 -- Existing behavior intentionally unchanged: required value may be edited/deleted after publication.
 insert into public.products(name,slug,product_type_id) values(tag||' required value',tag||'-r',required_type) returning id into p_value;
 insert into public.product_attribute_values(product_id,attribute_id,value_text) values(p_value,a,'before');
 update public.products set status='published' where id=p_value;
 update public.product_attribute_values set value_text='after' where product_id=p_value and attribute_id=a;
 assert (select value_text from public.product_attribute_values where product_id=p_value and attribute_id=a)='after';
 delete from public.product_attribute_values where product_id=p_value and attribute_id=a;
 assert (select status from public.products where id=p_value)='published';
 assert exists(select 1 from public.product_missing_required(p_value) where item_id=a);
end $test$;
set constraints all immediate;
reset role;

rollback;
