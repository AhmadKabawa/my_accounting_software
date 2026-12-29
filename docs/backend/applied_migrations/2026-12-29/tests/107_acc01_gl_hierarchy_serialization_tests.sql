-- Disposable test database, all fixtures restored by rollback.
begin;
set local lock_timeout='5s';
do $test$
declare a bigint;b bigint;c bigint;leaf bigint;tag text:='t107_'||left(gen_random_uuid()::text,10);details text;
begin
 insert into public.gl_accounts(code,name,account_type,normal_balance,is_postable)
 values(tag||'a','T107 root','ASSET','DEBIT',false) returning id into a;
 insert into public.gl_accounts(code,name,account_type,normal_balance,is_postable,parent_id)
 values(tag||'b','T107 child','ASSET','DEBIT',false,a) returning id into b;
 insert into public.gl_accounts(code,name,account_type,normal_balance,is_postable,parent_id)
 values(tag||'c','T107 nested','ASSET','DEBIT',false,b) returning id into c;
 insert into public.gl_accounts(code,name,account_type,normal_balance,is_postable,parent_id)
 values(tag||'d','T107 posting leaf','ASSET','DEBIT',true,c) returning id into leaf;
 begin
   update public.gl_accounts set parent_id=c where id=a;
   raise exception 'Indirect cycle accepted';
 exception when sqlstate 'ERP14' then
   get stacked diagnostics details=pg_exception_detail; assert details='GL_PARENT_CYCLE';
 end;
 begin
   update public.gl_accounts set parent_id=a where id=a;
   raise exception 'Self parent accepted';
 exception when check_violation then null;
 end;
 begin
   update public.gl_accounts set parent_id=leaf where id=a;
   raise exception 'Postable parent accepted';
 exception when sqlstate 'ERP14' then null;
 end;
 update public.gl_accounts set parent_id=null where id=b;
 update public.gl_accounts set parent_id=b where id=a;
 assert (select parent_id from public.gl_accounts where id=a)=b;
 begin
   update public.gl_accounts set parent_id=case when id=b then c else b end where id in (b,c);
   raise exception 'Multi-row cycle accepted';
 exception when sqlstate 'ERP14' then
   get stacked diagnostics details=pg_exception_detail; assert details='GL_PARENT_CYCLE';
 end;
 assert (select parent_id from public.gl_accounts where id=b) is null;
 assert not has_table_privilege('authenticated','erp.gl_hierarchy_write_lock','UPDATE');
 assert not has_function_privilege('authenticated','erp.assert_gl_hierarchy_acyclic()','EXECUTE');
end $test$;
select 'ACC-01 hierarchy SQL tests passed' result;
rollback;
