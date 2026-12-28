-- Restore the precise guarded source anchors; no payment or ledger rows removed.
-- Rollback removes the ability to recover/replay requests, so refuse if any durable
-- collection exists. Reconcile/deploy forward instead of deleting request history.
begin;
do $patch$
declare src text; anchor text; addition text:='  perform erp.pos_lock_payment_sales(pay.id);'||chr(10);
begin
  if exists(select 1 from erp.pos_collection_requests) then
    raise exception '80 rollback blocked: posted collection request history must be preserved';
  end if;
  src:=pg_get_functiondef('erp.post_payment_core(bigint)'::regprocedure);
  anchor:='  perform erp.assert_session_open(pay.pos_session_id);';
  if strpos(src,addition||anchor)=0 then raise exception '80 rollback payment core drift'; end if;
  execute replace(src,addition||anchor,anchor);
  src:=pg_get_functiondef('public.reverse_payment(bigint,text)'::regprocedure);
  anchor:='  v_session := erp.pos_lock_open_ledger_session(pay.pos_session_id);';
  if strpos(src,addition||anchor)=0 then raise exception '80 rollback reversal drift'; end if;
  execute replace(src,addition||anchor,anchor);
end $patch$;
drop function public.pos_cancel_collection(jsonb);
drop function public.pos_post_collection(jsonb);
drop function public.pos_collection_status(uuid);
drop function public.pos_collection_context(bigint,bigint);
drop function public.pos_collection_customers(bigint,text,integer);
drop function erp.pos_collection_reply(erp.pos_collection_requests);
drop function erp.pos_collection_debts(bigint,bigint,bigint);
drop function erp.pos_collection_scope(bigint);
drop function erp.pos_lock_payment_sales(bigint);
drop table erp.pos_collection_requests;
commit;
