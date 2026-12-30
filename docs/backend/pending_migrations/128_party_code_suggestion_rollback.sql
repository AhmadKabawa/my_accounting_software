begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $guard$
begin
  if md5(pg_get_functiondef(to_regprocedure('public.suggest_party_role_code(text)')))
       is distinct from '14449971aab872a6b1c35d0269f07a63' then
    raise exception '128 party code suggestion rollback guard failed';
  end if;
end $guard$;
revoke execute on function public.suggest_party_role_code(text) from authenticated;
do $verify$
begin
  if has_function_privilege('authenticated','public.suggest_party_role_code(text)','EXECUTE') then
    raise exception '128 candidate remains callable';
  end if;
end $verify$;
commit;
