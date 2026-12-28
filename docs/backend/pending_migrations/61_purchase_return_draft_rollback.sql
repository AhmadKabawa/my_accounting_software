begin;
drop function public.save_purchase_return_draft(bigint,jsonb,jsonb);
alter table public.purchase_returns drop column draft_request_id;
commit;
