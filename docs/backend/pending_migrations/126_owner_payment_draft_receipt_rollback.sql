-- Disable only 126 client endpoints. Keep all payment documents and receipt history.
begin;
set local lock_timeout = '4s';
set local search_path = pg_catalog, public;

do $retirement$
begin
  if to_regclass('erp.owner_payment_draft_receipts') is null or exists (
    select 1 from (values
      ('erp.owner_payment_draft_reply(uuid,bigint)', 'c6499861b51405211b0bb90503a0828a'),
      ('public.get_owner_payment_draft_receipt(uuid,bigint)', 'db47059c4a0917e1d3e64e1a9bfdcce9'),
      ('public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamp with time zone,bigint,bigint,bigint,numeric,text,text,text)', 'e204d829f93c694fab91778918eec715')
    ) b(signature,digest)
    left join pg_catalog.pg_proc p on p.oid=to_regprocedure(b.signature)
    where p.oid is null or md5(pg_get_functiondef(p.oid)) is distinct from b.digest
  ) or not has_function_privilege('authenticated','public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamptz,bigint,bigint,bigint,numeric,text,text,text)','EXECUTE')
     or not has_function_privilege('authenticated','public.get_owner_payment_draft_receipt(uuid,bigint)','EXECUTE') then
    raise exception '126 retirement requires the exact enabled receipt contract';
  end if;
end $retirement$;

revoke execute on function public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamptz,bigint,bigint,bigint,numeric,text,text,text) from authenticated;
revoke execute on function public.get_owner_payment_draft_receipt(uuid,bigint) from authenticated;

do $verify$
begin
  if exists (
    select 1 from unnest(array['anon','authenticated','service_role']) as roles(role_name)
    where has_function_privilege(role_name,'public.save_owner_payment_draft(uuid,bigint,bigint,bigint,text,timestamptz,bigint,bigint,bigint,numeric,text,text,text)','EXECUTE')
       or has_function_privilege(role_name,'public.get_owner_payment_draft_receipt(uuid,bigint)','EXECUTE')
       or has_function_privilege(role_name,'erp.owner_payment_draft_reply(uuid,bigint)','EXECUTE')
       or has_table_privilege(role_name,'erp.owner_payment_draft_receipts','SELECT, INSERT, UPDATE, DELETE')
  ) or not has_function_privilege('authenticated','public.post_payment(bigint)','EXECUTE')
     or not has_function_privilege('authenticated','public.reverse_payment(bigint,text)','EXECUTE') then
    raise exception '126 retirement produced unexpected client grants';
  end if;
end $verify$;

notify pgrst, 'reload schema';
commit;
