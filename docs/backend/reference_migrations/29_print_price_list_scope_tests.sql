begin;

do $$
declare
  signature constant text := 'public.get_product_print_data(bigint[],bigint[],bigint[],timestamptz,bigint)';
begin
  assert to_regprocedure('public.get_product_print_data(bigint[],bigint[],bigint[],timestamptz)') is null;
  assert has_function_privilege('authenticated', signature, 'EXECUTE');
  assert has_function_privilege('service_role', signature, 'EXECUTE');
  assert not has_function_privilege('anon', signature, 'EXECUTE');
end;
$$;

-- An authenticated session without pricing privileges cannot query an unknown list.
set local role authenticated;
select set_config('request.jwt.claims', '{"role":"authenticated"}', true);
do $$
begin
  perform public.get_product_print_data(array[1::bigint], array[-1::bigint]);
  raise exception 'Expected the price list scope guard to reject the request';
exception when sqlstate 'ERP16' then
  null;
end;
$$;

rollback;
