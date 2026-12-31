-- Run after the candidate migration in a disposable database without JWT claims.
begin;
do $$
declare
  signature constant text := 'public.branch_finance_activity(bigint,text,date,date,bigint[])';
begin
  if has_function_privilege('anon', signature, 'EXECUTE')
    or not has_function_privilege('authenticated', signature, 'EXECUTE')
    or (select prosecdef or provolatile <> 's' from pg_proc where oid = signature::regprocedure)
  then raise exception 'Invalid report privileges or volatility'; end if;
  begin
    perform public.branch_finance_activity(1,'income',current_date,current_date,'{}');
    raise exception 'Missing session was accepted';
  exception when insufficient_privilege then null;
  end;
end;
$$;
rollback;
