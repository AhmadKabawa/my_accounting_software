-- Targeted disable in an explicit transaction. Retain all receipts.
set local lock_timeout='4s';
do $guard$
begin
  if md5(pg_get_functiondef('erp.capture_invoice_creation()'::regprocedure))<>'ba18aab4ada9694fca4b7bd42ecfa659'
     or md5(pg_get_functiondef('public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb)'::regprocedure))<>'800ec595793a585dad00c6673ad86c3d'
     or md5(pg_get_functiondef('public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb)'::regprocedure))<>'a8166bc8a106e8146b4ec76b4417b3c8'
     or not exists(select 1 from pg_trigger where tgrelid='public.purchase_invoices'::regclass
       and tgname='trg_b70_invoice_creation' and tgfoid='erp.capture_invoice_creation()'::regprocedure and tgenabled='O') then
    raise exception 'Invoice receipt rollback baseline changed';
  end if;
end $guard$;
revoke execute on function public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb),
  public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb) from authenticated;
alter table public.purchase_invoices disable trigger trg_b70_invoice_creation;
do $acl$
begin
  if exists(select 1 from (values ('anon'),('authenticated'),('service_role')) r(role_name)
    where has_function_privilege(r.role_name,'public.get_purchase_invoice_draft_receipt(uuid,jsonb,jsonb)','EXECUTE')
       or has_function_privilege(r.role_name,'public.create_purchase_invoice_draft_once(uuid,jsonb,jsonb)','EXECUTE'))
     or not exists(select 1 from pg_trigger where tgrelid='public.purchase_invoices'::regclass
       and tgname='trg_b70_invoice_creation' and tgenabled='D') then
    raise exception 'B-70 invoice creation is still enabled';
  end if;
end $acl$;
