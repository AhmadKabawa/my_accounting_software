-- Security shape for public pricing/SKU RPC wrappers after helper isolation.
begin;

do $acceptance$
declare
  v_reserve_definer boolean;
  v_list_definer boolean;
begin
  select prosecdef into v_reserve_definer
    from pg_proc where oid='public.reserve_variant_skus(text[])'::regprocedure;
  select prosecdef into v_list_definer
    from pg_proc where oid='public.list_pricing_rule_details(text,bigint,text,integer,integer)'::regprocedure;

  if v_reserve_definer or v_list_definer then
    raise exception 'Public PostgREST wrappers must be SECURITY INVOKER';
  end if;

  if has_function_privilege('anon','public.reserve_variant_skus(text[])','EXECUTE')
     or has_function_privilege('anon','public.list_pricing_rule_details(text,bigint,text,integer,integer)','EXECUTE') then
    raise exception 'Anonymous role must not execute SKU or pricing list RPCs';
  end if;

  if not has_function_privilege('authenticated','public.reserve_variant_skus(text[])','EXECUTE')
     or not has_function_privilege('authenticated','public.list_pricing_rule_details(text,bigint,text,integer,integer)','EXECUTE') then
    raise exception 'Authenticated role must execute the permission-checked RPC wrappers';
  end if;
end;
$acceptance$;

rollback;
