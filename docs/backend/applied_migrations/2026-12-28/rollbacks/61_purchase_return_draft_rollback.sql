begin;
drop trigger trg_purchase_draft_refund_unique on public.payment_allocations;
drop function erp.guard_purchase_draft_refund();
drop function public.save_purchase_return_draft(bigint,jsonb,jsonb);
alter table public.purchase_returns drop column draft_request_id;
commit;
