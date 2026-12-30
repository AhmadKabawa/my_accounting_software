begin;
set local search_path=pg_catalog,public;
set local lock_timeout='4s';
do $guard$
begin
  if md5(pg_get_functiondef(to_regprocedure('public.search_inventory_picker_variants(bigint,text,bigint[],bigint,bigint,integer,boolean)')))
       is distinct from 'b0715317a975b7199b24fbb6193520ea' then
    raise exception '127 inventory picker rollback guard failed';
  end if;
end $guard$;
revoke execute on function public.search_inventory_picker_variants(bigint,text,bigint[],bigint,bigint,integer,boolean)
  from authenticated;
commit;
