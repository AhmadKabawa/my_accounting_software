begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if md5(pg_get_functiondef(to_regprocedure('public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)')))
       is distinct from '820132035f05ae4190523895bd5f9a0c'
     or md5(pg_get_functiondef(to_regprocedure('public.get_money_transfer_draft_receipt(uuid)')))
       is distinct from '3f7b410694d228e44f7c23ab18d65783' then
    raise exception '125 transfer draft rollback guard failed';
  end if;
end $guard$;
revoke execute on function public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)
  from authenticated;
revoke execute on function public.get_money_transfer_draft_receipt(uuid) from authenticated;
do $verify$
begin
  if has_function_privilege('authenticated','public.get_money_transfer_draft_receipt(uuid)','EXECUTE')
     or has_function_privilege('authenticated','public.save_money_transfer_draft(uuid,bigint,bigint,numeric,numeric,timestamptz,bigint,text)','EXECUTE') then
    raise exception '125 candidate remains callable';
  end if;
end $verify$;
commit;
