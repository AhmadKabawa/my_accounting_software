-- Test only. No signoff or policy change persists.
begin;
set local lock_timeout='5s';
set local statement_timeout='90s';
do $test$
declare
 admin uuid;
 other uuid:=gen_random_uuid(); tag text:='t106_'||left(gen_random_uuid()::text,12);
 party_key bigint; employee_key bigint; branch_id_test bigint:=1;
 snapshot text; evidence jsonb; details text;
begin
 select u.id into strict admin from public.users u join public.user_roles ur on ur.user_id=u.id
 join public.roles r on r.id=ur.role_id where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 insert into auth.users(id,email,aud,role) values(other,tag||'@example.invalid','authenticated','authenticated');
 insert into public.parties(party_type,name) values('PERSON',tag) returning id into party_key;
 insert into public.employees(party_id,branch_id,employee_code) values(party_key,branch_id_test,tag) returning id into employee_key;
 insert into public.users(id,employee_id,username,email) values(other,employee_key,tag,tag||'@example.invalid');
 insert into public.user_branch_access(user_id,branch_id,can_view,can_operate) values(other,branch_id_test,true,true);
 assert not has_table_privilege('authenticated','erp.opening_readiness_signoffs','SELECT');
 assert not has_function_privilege('anon','public.set_opening_cost_policy(bigint,boolean)','execute');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',other,'role','authenticated')::text,true);
 set local role authenticated;
 begin perform public.set_opening_cost_policy(1,false); raise exception 'Missing permission admitted'; exception when sqlstate 'ERP16' then null; end;
 begin perform public.approve_opening_readiness(1,'unapproved',true,true,true,'T106'); raise exception 'Missing approval permission admitted'; exception when sqlstate 'ERP16' then null; end;
 reset role;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 set local role authenticated;
 assert public.opening_readiness()?'is_ready' and public.opening_readiness()?'missing';
 assert (public.opening_readiness(1)->>'scope_branch_id')::bigint=1;
 assert not (public.opening_readiness(1)->>'is_ready')::boolean;
 begin perform public.set_opening_cost_policy(1,true); raise exception 'Unsigned policy enabled';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='OPENING_NOT_READY'; end;
 begin perform public.set_opening_cost_policy(null,true); raise exception 'Unsigned global policy enabled';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='OPENING_NOT_READY'; end;
 assert public.set_opening_cost_policy(1,false)='N';
 snapshot:=public.opening_readiness(1)->>'snapshot';
 begin perform public.approve_opening_readiness(1,snapshot,true,true,false,'T106 rollback');
   raise exception 'Missing zero approvals accepted'; exception when sqlstate 'ERP22' then null; end;
 evidence:=public.approve_opening_readiness(1,snapshot,true,true,true,'T106 rollback only');
 assert (evidence->>'is_ready')::boolean and evidence->'missing'='[]'::jsonb;
 assert public.set_opening_cost_policy(1,true)='Y';
 assert public.set_opening_cost_policy(1,false)='N';
 assert not (public.opening_readiness(2)->>'is_ready')::boolean;
 begin perform public.set_opening_cost_policy(2,true); raise exception 'Branch 1 signoff authorized branch 2';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='OPENING_NOT_READY'; end;
 -- A later change to the approved snapshot must be rejected at write time.
 reset role;
 perform erp.sys_begin();
 update public.inventory_balances set quantity_on_hand=quantity_on_hand+1 where variant_id=5 and warehouse_id=1;
 assert found;
 set local role authenticated;
 assert public.opening_readiness(1)->>'snapshot'<>snapshot;
 begin perform public.set_opening_cost_policy(1,true); raise exception 'Stale readiness accepted';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='OPENING_NOT_READY'; end;
 assert public.set_opening_cost_policy(1,false)='N';
 reset role;
 -- The direct table path also invokes the trigger.
 begin
   update public.settings set value_text='Y' where scope_type='GLOBAL' and setting_key='REQUIRE_COST_ON_SALE';
   raise exception 'Direct table write bypassed readiness';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='OPENING_NOT_READY'; end;
 begin update public.settings set value_text='ALLOW' where scope_type='GLOBAL' and setting_key='NEGATIVE_STOCK_POLICY'; raise exception 'Unsupported negative-stock policy accepted';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='INVALID_SETTING_VALUE'; end;
 begin update public.settings set value_text='UNSUPPORTED' where scope_type='GLOBAL' and setting_key='COST_METHOD'; raise exception 'Unsupported cost method accepted';
 exception when sqlstate 'ERP22' then get stacked diagnostics details=pg_exception_detail; assert details='INVALID_SETTING_VALUE'; end;
 update public.settings set value_text='AVG' where scope_type='GLOBAL' and setting_key='COST_METHOD';
 assert found;
end $test$;
select 'B74 SQL validation passed' result;
rollback;
