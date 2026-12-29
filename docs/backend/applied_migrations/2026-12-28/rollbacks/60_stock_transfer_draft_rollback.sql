-- Owner-run rollback; does not delete any transfers.
begin;
drop function if exists public.save_stock_transfer_draft(bigint,jsonb,jsonb);
commit;
