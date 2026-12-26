-- Owner-run rollback. Preserve committed sales, movements, reconciliations
-- and idempotency records. Refuse to restore the prior unique index if doing
-- so would require deleting reconciliation history. Use a forward fix then.
begin;
do $$
begin
  if exists(select 1 from public.cash_reconciliations
    where pos_session_id is not null and status<>'CANCELLED'
    group by pos_session_id,financial_account_id having count(*)>1) then
    raise exception 'Cannot restore pre-57 index without losing reversal history; use a forward fix';
  end if;
end $$;
drop trigger if exists trg_pos_recon_expected_v57 on public.cash_reconciliations;
drop trigger if exists trg_pos_sale_post_v57 on public.sales;
drop trigger if exists trg_pos_draft_v57 on public.sale_items;
drop trigger if exists trg_pos_draft_v57 on public.sales;
drop trigger if exists trg_pos_ledger_lock_v57 on public.financial_transactions;
drop trigger if exists trg_pos_opening_v57 on public.pos_session_balances;
drop trigger if exists trg_pos_shift_v57 on public.pos_sessions;
drop function if exists public.pos_catalog_lookup(bigint,bigint,text,boolean,boolean,bigint,text,text,integer,bigint,bigint);
drop function if exists public.pos_held_drafts(bigint);
drop function if exists public.pos_customer_search(bigint,text,integer);
drop function if exists public.pos_sale_policy(bigint);
drop function if exists public.pos_customer_context(bigint,bigint,bigint);
drop function if exists public.pos_reconciliations(bigint);
drop function if exists public.pos_close_shift(bigint,jsonb);
drop function if exists public.pos_expected_cash(bigint,jsonb);
drop function if exists public.pos_cash_currencies(bigint);
drop function if exists public.pos_shift_summary(bigint);
drop function if exists public.pos_reverse_reconciliation(bigint,text);
drop function if exists public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean);
drop function if exists public.pos_checkout_status(uuid);
drop function if exists public.pos_payment_preview(bigint,bigint,jsonb,jsonb);
drop function if exists public.pos_payment_accounts(bigint);
drop function if exists public.pos_refresh_draft_prices(bigint,uuid);
drop function if exists public.pos_discard_draft(bigint,uuid);
drop function if exists public.pos_read_draft(bigint,uuid);
drop function if exists public.pos_save_draft(bigint,uuid,jsonb,jsonb);
drop function if exists public.pos_open_shift(uuid,bigint,jsonb);
drop function if exists public.pos_opening_currencies(bigint);
drop function if exists erp.pos_recon_expected_guard_v57();
drop function if exists erp.pos_cash_count_plan(bigint,bigint,jsonb);
drop function if exists erp.pos_cash_accounts_to_count(bigint,bigint);
drop function if exists erp.pos_plan_payment(bigint,bigint,bigint,jsonb,jsonb,timestamptz);
drop function if exists erp.pos_expected_for_account(bigint,bigint,bigint);
drop function if exists erp.pos_sale_post_guard_v57();
drop function if exists erp.pos_draft_guard_v57();
drop function if exists erp.pos_require_draft(bigint,uuid);
drop function if exists erp.pos_sale_snapshot(bigint);
drop function if exists erp.pos_shift_guard_v57();
drop function if exists erp.pos_opening_guard_v57();
drop function if exists erp.pos_ledger_lock_v57();
drop function if exists erp.pos_number(text,boolean);
drop function if exists erp.pos_tender_accounts(bigint);
drop function if exists erp.pos_require_session(bigint,boolean);
drop index if exists public.ux_cash_recon_session_account;
create unique index ux_cash_recon_session_account on public.cash_reconciliations(pos_session_id,financial_account_id)
  where pos_session_id is not null and status<>'CANCELLED';
-- Keep the private request table and its restrictions: dropping committed
-- identifiers would lose recovery evidence; reapplication reuses it.
commit;
