-- Smoke only; does not replace the original numeric/branch fixture suite.
begin;
set local role authenticated;
do $$ declare sig text := 'public.get_d1_report(text,date,date,bigint,bigint,text,text,integer,integer,text,boolean)'; begin
 assert not has_function_privilege('anon',sig,'execute');
 assert has_function_privilege('authenticated',sig,'execute');
 perform set_config('request.jwt.claims','{"role":"authenticated"}',true);
 begin
  perform public.get_d1_report('sales',current_date,current_date,-1,null,'','',1,25,'dimension',true);
  raise exception 'missing identity admitted';
 exception when insufficient_privilege or sqlstate 'ERP16' then null;
 end;
end $$;
rollback;
