-- Run only against the test database after applying migration 56.
begin;
set local role authenticated;
do $$
begin
  if has_function_privilege('anon',
    'public.get_deferred_expense_page(bigint,text,text,text,boolean,integer,integer)', 'execute')
    or has_function_privilege('anon',
    'public.get_fx_revaluation_page(bigint,text,text,text,boolean,integer,integer)', 'execute') then
    raise exception 'Anonymous users can execute a finance document read';
  end if;
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '{}', true);
  begin
    perform public.get_deferred_expense_page(-1,'',null,'date',false,1,1);
    raise exception 'Unscoped deferred expenses were exposed';
  exception when sqlstate 'ERP16' then null;
  end;
  begin
    perform public.get_fx_revaluation_page(-1,'',null,'end',false,1,1);
    raise exception 'Unscoped revaluation periods were exposed';
  exception when sqlstate 'ERP16' then null;
  end;
end
$$;
rollback;
