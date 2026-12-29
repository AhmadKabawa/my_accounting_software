-- B8 already exists in the identified test schema. Contract check only; no replacement.
begin;
do $$ begin
  if to_regprocedure('public.get_allowed_price_lists(bigint,bigint,bigint)') is null then
    raise exception 'Missing get_allowed_price_lists';
  end if;
  if not has_function_privilege('authenticated','public.get_allowed_price_lists(bigint,bigint,bigint)','execute') then
    raise exception 'Authenticated role cannot call allowed price lists';
  end if;
end $$;
rollback;
