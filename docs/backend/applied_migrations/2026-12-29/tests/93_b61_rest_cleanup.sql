-- Exact test-only cleanup. Logout the ephemeral JWT before running.
begin;
set local lock_timeout='4s';
do $cleanup$
declare uid uuid:='be9af82d-d540-400c-812b-12d98c6090d6'; tag text:='t_jwt_b61_13c035d622'; emp bigint; party_key bigint; pids bigint[]; types bigint[]; a bigint; os bigint; previous_audit_count bigint; removed_count bigint;
begin
 if tag not like 't_jwt_b61_%' then raise exception 'unexpected fixture tag'; end if;
 if not exists(select 1 from auth.users where id=uid and email=tag||'@example.invalid')
   or not exists(select 1 from public.users where id=uid and username=tag and email=tag||'@example.invalid')
 then raise exception 'account is not the expected disposable fixture'; end if;
 perform set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
 select u.employee_id,e.party_id into emp,party_key from public.users u join public.employees e on e.id=u.employee_id where u.id=uid and e.employee_code=tag;
 if emp is null or not exists(select 1 from public.parties where id=party_key and name=tag) then raise exception 'employee/party ownership check failed'; end if;
 select coalesce(array_agg(id),'{}'::bigint[]) into pids from public.products where slug in (tag||'-variant',tag||'-attribute',tag||'-empty',tag||'-published',tag||'-draft',tag||'-option',tag||'-value');
 select coalesce(array_agg(id),'{}'::bigint[]) into types from public.product_types where code in(tag||'a',tag||'b',tag||'c');
 select id into a from public.attributes where code=tag||'attr';
 select id into os from public.option_sets where code=tag||'opt';
 if exists(select 1 from public.products where product_type_id=any(types) and not (id=any(pids))) then raise exception 'nonfixture product references fixture type'; end if;
 if exists(select 1 from public.product_attribute_values where attribute_id=a and not (product_id=any(pids))) then raise exception 'nonfixture attribute reference'; end if;
 if exists(select 1 from public.product_option_values where option_set_id=os and not (product_id=any(pids))) then raise exception 'nonfixture option reference'; end if;
 delete from public.product_variants where product_id=any(pids) and sku=tag||'-sku';
 delete from public.products where id=any(pids);
 delete from public.product_type_attributes where product_type_id=any(types) and attribute_id=a;
 delete from public.product_type_option_sets where product_type_id=any(types) and option_set_id=os;
 delete from public.product_types where id=any(types);
 delete from public.attributes where id=a;
 delete from public.options where option_set_id=os and code=tag||'opt1';
 delete from public.option_sets where id=os;
 delete from public.user_branch_access where user_id=uid;
 delete from public.user_roles where user_id=uid;
 -- audit_logs has a restrictive FK to users; remove only this verified synthetic actor's logs.
 lock table public.audit_logs in access exclusive mode;
 select count(*) into previous_audit_count from public.audit_logs where user_id=uid;
 alter table public.audit_logs disable trigger trg_append_only;
 delete from public.audit_logs where user_id=uid;
 get diagnostics removed_count=row_count;
 alter table public.audit_logs enable trigger trg_append_only;
 assert removed_count=previous_audit_count;
 delete from public.users where id=uid and username=tag;
 delete from public.employees where id=emp and employee_code=tag;
 delete from public.parties where id=party_key and name=tag;
 delete from auth.users where id=uid and email=tag||'@example.invalid';
 assert not exists(select 1 from auth.users where id=uid);
 assert not exists(select 1 from public.users where id=uid);
 assert not exists(select 1 from public.products where id=any(pids));
end $cleanup$;
commit;
select not exists(select 1 from auth.users where id='be9af82d-d540-400c-812b-12d98c6090d6') as auth_removed,
 not exists(select 1 from public.users where id='be9af82d-d540-400c-812b-12d98c6090d6') as user_removed,
 not exists(select 1 from public.products where slug in ('t_jwt_b61_13c035d622-variant','t_jwt_b61_13c035d622-attribute','t_jwt_b61_13c035d622-empty','t_jwt_b61_13c035d622-published','t_jwt_b61_13c035d622-draft','t_jwt_b61_13c035d622-option','t_jwt_b61_13c035d622-value')) as products_removed,
 (select tgenabled='O' from pg_trigger where tgrelid='public.audit_logs'::regclass and tgname='trg_append_only') as audit_guard_enabled;;
