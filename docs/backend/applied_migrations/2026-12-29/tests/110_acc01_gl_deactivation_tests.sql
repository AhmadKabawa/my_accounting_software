begin;
set local lock_timeout='5s';
do $tests$
declare admin uuid; tag text:='T110_'||left(gen_random_uuid()::text,10); target bigint;parent bigint;child bigint;cat bigint; j bigint; second_account bigint; state jsonb; d text;
begin
 select u.id into strict admin from public.users u join public.user_roles ur on ur.user_id=u.id join public.roles r on r.id=ur.role_id
 where u.is_active and r.is_active and r.code='SUPER_ADMIN' order by u.id limit 1;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 insert into public.gl_accounts(code,name,account_type,normal_balance,is_postable) values(tag||'p',tag,'ASSET','DEBIT',false) returning id into parent;
 insert into public.gl_accounts(code,name,account_type,normal_balance,parent_id) values(tag||'c',tag,'ASSET','DEBIT',parent) returning id into child;
 insert into public.gl_accounts(code,name,account_type,normal_balance) values(tag||'t',tag,'EXPENSE','DEBIT') returning id into target;
 insert into public.expense_categories(name,code,gl_account_id) values(tag,tag,target) returning id into cat;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',gen_random_uuid(),'role','authenticated')::text,true);
 set local role authenticated;
 begin perform public.deactivate_gl_account(target); raise exception 'Unauthorized deactivation admitted'; exception when sqlstate 'ERP16' then null; end;
 perform set_config('request.jwt.claims',jsonb_build_object('sub',admin,'role','authenticated')::text,true);
 state:=public.gl_account_deactivation_snapshot(parent);
 assert (state#>>'{references,active_children}')::int=1 and not (state->>'can_deactivate')::boolean;
 begin perform public.deactivate_gl_account(parent); raise exception 'Parent with active child deactivated';
 exception when sqlstate 'ERP22' then get stacked diagnostics d=pg_exception_detail; assert d='GL_ACCOUNT_IN_USE'; end;
 state:=public.gl_account_deactivation_snapshot(target);
 assert (state#>>'{references,expense_categories}')::int=1 and not (state->>'can_deactivate')::boolean;
 begin update public.gl_accounts set is_active=false where id=target; raise exception 'Direct update bypassed blocker';
 exception when sqlstate 'ERP22' then get stacked diagnostics d=pg_exception_detail; assert d='GL_ACCOUNT_IN_USE'; end;
 reset role;
 delete from public.expense_categories where id=cat;
 set local role authenticated;
 assert (public.gl_account_deactivation_snapshot(target)->>'can_deactivate')::boolean;
 state:=public.deactivate_gl_account(target);
 assert not (state->>'active')::boolean and (state->>'invalid_mapping_count')::int=0;
 assert not (public.deactivate_gl_account(target)->>'active')::boolean;
 begin insert into public.expense_categories(name,code,gl_account_id) values(tag,tag,target);
 raise exception 'Inactive account accepted in a new mapping';
 exception when sqlstate 'ERP09' then null; end;
 reset role;
 select id into strict second_account from public.gl_accounts where is_active and is_postable and id<>child order by id limit 1;
 j:=erp.post_journal(erp.local_date(),1,tag||' journal evidence',null,null,
   jsonb_build_array(jsonb_build_object('acct',child,'d',1),jsonb_build_object('acct',second_account,'c',1)));
 set local role authenticated;
 state:=public.gl_account_deactivation_snapshot(child);
 assert (state#>>'{references,journal_entry_lines}')::int=1 and not (state->>'can_deactivate')::boolean;
 begin perform public.deactivate_gl_account(child); raise exception 'Historical account deactivated';
 exception when sqlstate 'ERP22' then null; end;
 reset role;
end $tests$;
select 'ACC-01 deactivation, references and mapping tests passed' result;
rollback;