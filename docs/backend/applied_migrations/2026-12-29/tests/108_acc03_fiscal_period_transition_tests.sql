begin;
set local lock_timeout='5s';
do $test$
declare admin uuid; uid uuid:=gen_random_uuid(); tag text:='T108_'||left(gen_random_uuid()::text,12);
 party_key bigint;employee_key bigint;role_key bigint;p_period bigint;journal bigint; result jsonb;detail text;
begin
 select u.id into strict admin from public.users u join public.user_roles ur on ur.user_id=u.id join public.roles r on r.id=ur.role_id
 where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 insert into public.roles(code,name) values(tag,tag) returning id into role_key;
 insert into public.role_permissions(role_id,permission_id) select role_key,id from public.permissions where code='accounting.manage';
 insert into auth.users(id,email,aud,role) values(uid,lower(tag)||'@example.invalid','authenticated','authenticated');
 insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_key;
 insert into public.employees(party_id,branch_id,employee_code) values(party_key,1,tag) returning id into employee_key;
 insert into public.users(id,employee_id,username,email) values(uid,employee_key,tag,lower(tag)||'@example.invalid');
 insert into public.user_roles(user_id,role_id) values(uid,role_key);
 insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(uid,1,true,true);
 assert not exists(select 1 from public.fiscal_periods where date '2080-01-15' between start_date and end_date);
 insert into public.fiscal_periods(name,start_date,end_date) values(tag,'2080-01-01','2080-01-31') returning id into p_period;
 insert into public.journal_entries(entry_number,entry_date,fiscal_period_id,branch_id,description)
 values(tag,'2080-01-15',p_period,2,'Rollback-only draft in another branch') returning id into journal;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',uid,'role','authenticated')::text,true);
 set local role authenticated;
 begin perform public.set_fiscal_period_status(p_period,'OPEN','CLOSED'); raise exception 'Manage-only actor closed period';
 exception when sqlstate 'ERP16' then null; end;
 begin update public.fiscal_periods set status='CLOSED' where id=p_period;
   raise exception 'Manage-only actor bypassed RPC'; exception when sqlstate 'ERP16' then null; end;
 begin insert into public.fiscal_periods(name,start_date,end_date,status) values(tag||'-denied','2080-02-01','2080-02-28','CLOSED');
   raise exception 'Manage-only actor created closed period'; exception when sqlstate 'ERP16' then null; end;
 reset role;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 set local role authenticated;
 result:=public.set_fiscal_period_status(p_period,'OPEN','CLOSED');
 assert result->>'blocked'='DRAFT_JOURNALS' and (result->>'draft_count')::int=1 and result->>'status'='OPEN';
 begin update public.fiscal_periods set status='CLOSED' where id=p_period;
   raise exception 'Direct close bypassed count';
 exception when sqlstate 'ERP08' then get stacked diagnostics detail=pg_exception_detail; assert detail='FISCAL_PERIOD_HAS_DRAFTS:1'; end;
 delete from public.journal_entries where id=journal;
 result:=public.set_fiscal_period_status(p_period,'OPEN','CLOSED');
 assert result->>'status'='CLOSED' and result->>'closed_by'=admin::text and result->>'closed_at' is not null;
 begin insert into public.journal_entries(entry_number,entry_date,fiscal_period_id,branch_id)
 values(tag||'-denied','2080-01-15',p_period,1);
 raise exception 'Draft inserted into closed period'; exception when sqlstate 'ERP08' then null; end;
 begin perform public.set_fiscal_period_status(p_period,'OPEN','LOCKED'); raise exception 'Stale state accepted';
 exception when sqlstate 'ERP22' then get stacked diagnostics detail=pg_exception_detail; assert detail='FISCAL_PERIOD_STATE_CHANGED'; end;
 result:=public.set_fiscal_period_status(p_period,'CLOSED','OPEN');
 assert result->>'status'='OPEN' and result->>'reopened_by'=admin::text and result->>'reopened_at' is not null;
 assert not has_function_privilege('anon','public.set_fiscal_period_status(bigint,text,text)','execute');
 reset role;
end $test$;
select 'ACC-03 fiscal period transition passed' result;
rollback;