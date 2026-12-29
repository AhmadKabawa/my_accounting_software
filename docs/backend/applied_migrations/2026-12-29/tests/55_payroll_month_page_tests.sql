-- Run only against the test database after applying migration 55.
begin;
set local role authenticated;
do $$
begin
  if has_function_privilege('anon',
    'public.get_payroll_month_page(bigint,date,text,bigint,text,text,boolean,integer,integer)', 'execute') then
    raise exception 'Anonymous users can execute the payroll month read';
  end if;
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claims', '{}', true);
  begin
    perform public.get_payroll_month_page(-1,null,'',null,null,'name',true,1,1);
    raise exception 'Unscoped payroll month was exposed';
  exception when sqlstate 'ERP16' then null;
  end;
end
$$;
rollback;
