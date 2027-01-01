-- Restore the precise wrapper only if this proposal is still installed.
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $patch$
declare
  target regprocedure := 'public.post_payment(bigint)'::regprocedure;
  original text := pg_get_functiondef(target);
  addition text := $addition$
    if pay.status='DRAFT' then
      perform 1 from public.payment_reasons r
        where r.id=pay.reason_id and r.is_active and r.gl_account_id is not null
          and r.applies_to='PAYMENT' and r.payment_type=pay.payment_type
        for share;
      if not found then
        perform erp.raise_err('ERP17','REASON_MISMATCH','Owner payment reason unavailable','OWNER_REASON_UNAVAILABLE');
      end if;
    end if;$addition$;
begin
  if md5(original)<>'31849ee5c55f059db4d6a5965e056635'
     or md5(replace(original,addition,''))<>'8763710a7199003013f4587c4b227216'
     or md5(pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure))<>'54c71796398bbd540843c4a18cf0697c'
     or not exists (select 1 from pg_proc where oid=target and proowner='postgres'::regrole and prosecdef
       and proconfig=array['search_path=""']
       and proacl::text='{postgres=X/postgres,authenticated=X/postgres,service_role=X/postgres}') then
    raise exception 'Owner posting rollback baseline changed';
  end if;
  execute replace(original,addition,'');
  if md5(pg_get_functiondef(target))<>'8763710a7199003013f4587c4b227216' then
    raise exception 'Owner posting wrapper did not return to baseline';
  end if;
end $patch$;
