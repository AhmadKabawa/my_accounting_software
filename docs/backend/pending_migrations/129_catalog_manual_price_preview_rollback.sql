begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $guard$
begin
  if md5(pg_get_functiondef(to_regprocedure('public.preview_manual_variant_price(bigint[],bigint,numeric,bigint)')))
       is distinct from '27d0b4c48b2ea9f49c1b8be000c9e5d0' then
    raise exception '129 manual preview rollback guard failed';
  end if;
end $guard$;
revoke execute on function public.preview_manual_variant_price(bigint[],bigint,numeric,bigint) from authenticated;
do $verify$
begin
  if has_function_privilege('authenticated','public.preview_manual_variant_price(bigint[],bigint,numeric,bigint)','EXECUTE') then
    raise exception '129 candidate remains callable';
  end if;
end $verify$;
commit;
