-- Test only on mgtkjmkaydqrugvhplci; existing authorized fixture.
begin;
set local role authenticated;
do $test$
declare sig text := 'public.create_employee_atomic(uuid,bigint,bigint,text,text,text,text,date,boolean)'; b bigint; u uuid := 'e509914b-a309-4da1-8dab-210860c32e35'; req uuid := gen_random_uuid(); a jsonb; r jsonb; d text; label text := 't91-'||left(req::text,8);
begin
 assert not has_function_privilege('anon',sig,'execute') and has_function_privilege('authenticated',sig,'execute');
 assert (select prosecdef from pg_proc where oid=sig::regprocedure);
 assert not has_table_privilege('authenticated','erp.employee_create_requests','select');
 perform set_config('request.jwt.claims',jsonb_build_object('sub',u,'role','authenticated')::text,true);
 select id into b from public.branches where is_active and erp.can_access_branch(id,true) order by id limit 1;
 assert b is not null;
 a := public.create_employee_atomic(req,b,null,label,null,label,null,current_date,true);
 r := public.create_employee_atomic(req,b,null,label,null,label,null,current_date,true);
 assert a->>'employee_id'=r->>'employee_id' and a->>'party_id'=r->>'party_id' and (r->>'replayed')::boolean and not (a->>'replayed')::boolean;
 begin
 perform public.create_employee_atomic(req,b,null,label||'-changed',null,label,null,current_date,true);
 raise exception 'request conflict accepted';
 exception when sqlstate 'ERP22' then get stacked diagnostics d=pg_exception_detail; assert d='EMPLOYEE_REQUEST_CONFLICT'; end;
 begin
 perform public.create_employee_atomic(gen_random_uuid(),-1,null,label,null,null,null,current_date,true);
 raise exception 'invalid branch accepted';
 exception when sqlstate 'ERP16' then get stacked diagnostics d=pg_exception_detail; assert d='EMPLOYEE_BRANCH'; end;
 perform set_config('request.jwt.claims','{"role":"authenticated"}',true);
 begin
 perform public.create_employee_atomic(gen_random_uuid(),b,null,label,null,null,null,current_date,true);
 raise exception 'missing identity accepted';
 exception when sqlstate 'ERP16' then null; end;
end $test$;
rollback;
