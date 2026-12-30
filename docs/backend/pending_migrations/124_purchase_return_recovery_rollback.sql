begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if not exists (
    select 1 from pg_trigger t where t.tgrelid='public.purchase_returns'::regclass
      and t.tgname='trg_n05_purchase_return_recovery' and t.tgenabled='O'
      and pg_get_triggerdef(t.oid)=$expected$CREATE TRIGGER trg_n05_purchase_return_recovery AFTER INSERT ON public.purchase_returns FOR EACH ROW EXECUTE FUNCTION erp.capture_purchase_return_recovery()$expected$
  ) or not exists (
    select 1 from pg_proc p where p.oid=to_regprocedure('erp.capture_purchase_return_recovery()')
      and md5(pg_get_functiondef(p.oid))='3836d285a7e34ff105c19266cca249fc'
  ) or not exists (
    select 1 from pg_proc p where p.oid=to_regprocedure('public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)')
      and md5(pg_get_functiondef(p.oid))='3c282ce454b48d0cf3703cbf6c2493a1'
      and has_function_privilege('authenticated',p.oid,'EXECUTE')
      and not has_function_privilege('anon',p.oid,'EXECUTE')
      and not has_function_privilege('service_role',p.oid,'EXECUTE')
  ) then
    raise exception '124 recovery candidate rollback guard failed';
  end if;
end $guard$;
alter table public.purchase_returns disable trigger trg_n05_purchase_return_recovery;
revoke execute on function public.recover_purchase_return_drafts(bigint,uuid,bigint,integer) from authenticated;
do $verify_rollback$
begin
  if not exists (
     select 1 from pg_trigger where tgrelid='public.purchase_returns'::regclass
       and tgname='trg_n05_purchase_return_recovery' and tgenabled='D'
  ) or has_function_privilege('authenticated','public.recover_purchase_return_drafts(bigint,uuid,bigint,integer)','EXECUTE') then
    raise exception '124 recovery feature remains available after rollback';
  end if;
end $verify_rollback$;
commit;
