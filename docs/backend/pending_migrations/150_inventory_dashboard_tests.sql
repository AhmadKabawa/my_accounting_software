begin;
do $$
begin
  assert not (select prosecdef from pg_proc where oid='public.get_inventory_dashboard(jsonb)'::regprocedure);
  assert not has_function_privilege('anon','public.get_inventory_dashboard(jsonb)','EXECUTE');
  assert has_function_privilege('authenticated','public.get_inventory_dashboard(jsonb)','EXECUTE');
  begin
    perform public.get_inventory_dashboard('{}');
    raise exception 'missing scope must be rejected';
  exception when insufficient_privilege then null;
  end;
end $$;
rollback;
