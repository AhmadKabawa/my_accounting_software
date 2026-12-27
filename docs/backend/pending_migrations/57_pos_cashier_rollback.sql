-- Owner-run rollback. Preserve committed sales, movements, reconciliations
-- count evidence and idempotency records. Refuse to restore the old index if doing
-- so would require deleting reconciliation history. Use a forward fix then.
begin;
set local lock_timeout = '5s';
lock table public.cash_reconciliations in share row exclusive mode;

do $$
begin
  if exists(select 1 from public.cash_reconciliations
    where pos_session_id is not null and status<>'CANCELLED'
    group by pos_session_id,financial_account_id having count(*)>1) then
    raise exception 'Cannot restore pre-57 index without losing reversal history; use a forward fix';
  end if;
end $$;
-- Restore the pre-57 view definitions before removing the policies and
-- functions on which the migration's view definitions depend.
create or replace view public.v_account_balances with (security_invoker=true) as
SELECT a.id AS gl_account_id,
    a.code,
    a.name,
    a.account_type,
    a.normal_balance,
    a.parent_id,
    a.is_postable,
    COALESCE(sum(l.debit_base), (0)::numeric) AS debit_base,
    COALESCE(sum(l.credit_base), (0)::numeric) AS credit_base,
    COALESCE(sum(
        CASE a.normal_balance
            WHEN 'DEBIT'::text THEN (l.debit_base - l.credit_base)
            ELSE (l.credit_base - l.debit_base)
        END), (0)::numeric) AS balance_base
   FROM (public.gl_accounts a
     LEFT JOIN (public.journal_entry_lines l
     JOIN public.journal_entries e ON (((e.id = l.journal_entry_id) AND ((e.status)::text = ANY ((ARRAY['POSTED'::character varying, 'REVERSED'::character varying])::text[]))))) ON ((l.gl_account_id = a.id)))
  GROUP BY a.id, a.code, a.name, a.account_type, a.normal_balance, a.parent_id, a.is_postable;

create or replace view public.v_financial_account_balances with (security_invoker=true) as
SELECT fa.id AS financial_account_id,
    fa.name,
    fa.type,
    fa.branch_id,
    fa.currency_id,
    cu.code AS currency_code,
    COALESCE(sum(
        CASE t.direction
            WHEN 'IN'::text THEN t.amount
            ELSE (- t.amount)
        END), (0)::numeric) AS balance,
    COALESCE(sum(
        CASE t.direction
            WHEN 'IN'::text THEN t.amount
            ELSE NULL::numeric
        END), (0)::numeric) AS total_in,
    COALESCE(sum(
        CASE t.direction
            WHEN 'OUT'::text THEN t.amount
            ELSE NULL::numeric
        END), (0)::numeric) AS total_out,
    max(t.transaction_date) AS last_transaction_date,
    fa.is_active
   FROM ((public.financial_accounts fa
     LEFT JOIN public.currencies cu ON ((cu.id = fa.currency_id)))
     LEFT JOIN public.financial_transactions t ON ((t.financial_account_id = fa.id)))
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;

create or replace view public.v_open_documents with (security_invoker=true) as
SELECT 'SALE'::text AS doc_type,
    s.id AS doc_id,
    s.invoice_number AS doc_number,
    s.branch_id,
    c.party_id,
    p.name AS party_name,
    s.currency_id,
    s.sale_date AS doc_date,
    s.due_date,
    s.total_amount,
    COALESCE(a.paid, (0)::numeric) AS paid_amount,
    (s.total_amount - COALESCE(a.paid, (0)::numeric)) AS remaining_amount,
    s.payment_status,
        CASE
            WHEN ((s.due_date IS NOT NULL) AND (s.due_date < CURRENT_DATE)) THEN (CURRENT_DATE - s.due_date)
            ELSE 0
        END AS days_overdue
   FROM (((public.sales s
     LEFT JOIN public.customers c ON ((c.id = s.customer_id)))
     LEFT JOIN public.parties p ON ((p.id = c.party_id)))
     LEFT JOIN LATERAL ( SELECT sum(pa.settled_amount) AS paid
           FROM (public.payment_allocations pa
             JOIN public.payments pm ON ((pm.id = pa.payment_id)))
          WHERE ((pa.sale_id = s.id) AND ((pa.allocation_type)::text = ANY ((ARRAY['DEBT'::character varying, 'ADVANCE_APPLICATION'::character varying])::text[])) AND ((pm.status)::text = 'POSTED'::text))) a ON (true))
  WHERE (((s.doc_status)::text = 'POSTED'::text) AND ((s.payment_status)::text <> 'PAID'::text))
UNION ALL
 SELECT 'PURCHASE'::text AS doc_type,
    pi.id AS doc_id,
    COALESCE(pi.invoice_number, ((pi.id)::text)::character varying) AS doc_number,
    pi.branch_id,
    sp.party_id,
    p.name AS party_name,
    pi.currency_id,
    pi.invoice_date AS doc_date,
    pi.due_date,
    pi.total_amount,
    COALESCE(a.paid, (0)::numeric) AS paid_amount,
    (pi.total_amount - COALESCE(a.paid, (0)::numeric)) AS remaining_amount,
    pi.payment_status,
        CASE
            WHEN ((pi.due_date IS NOT NULL) AND (pi.due_date < CURRENT_DATE)) THEN (CURRENT_DATE - pi.due_date)
            ELSE 0
        END AS days_overdue
   FROM (((public.purchase_invoices pi
     LEFT JOIN public.suppliers sp ON ((sp.id = pi.supplier_id)))
     LEFT JOIN public.parties p ON ((p.id = sp.party_id)))
     LEFT JOIN LATERAL ( SELECT sum(pa.settled_amount) AS paid
           FROM (public.payment_allocations pa
             JOIN public.payments pm ON ((pm.id = pa.payment_id)))
          WHERE ((pa.purchase_invoice_id = pi.id) AND ((pa.allocation_type)::text = ANY ((ARRAY['DEBT'::character varying, 'ADVANCE_APPLICATION'::character varying])::text[])) AND ((pm.status)::text = 'POSTED'::text))) a ON (true))
  WHERE (((pi.doc_status)::text = 'POSTED'::text) AND ((pi.payment_status)::text <> 'PAID'::text));

create or replace view public.v_party_balances with (security_invoker=true) as
SELECT l.party_id,
    p.name AS party_name,
    p.party_type,
    (EXISTS ( SELECT 1
           FROM public.customers c
          WHERE (c.party_id = l.party_id))) AS is_customer,
    (EXISTS ( SELECT 1
           FROM public.suppliers s
          WHERE (s.party_id = l.party_id))) AS is_supplier,
    l.currency_id,
    cu.code AS currency_code,
    sum(l.debit) AS total_debit,
    sum(l.credit) AS total_credit,
    sum((l.debit - l.credit)) AS balance,
    max(l.entry_date) AS last_entry_date
   FROM ((public.party_ledger_entries l
     LEFT JOIN public.parties p ON ((p.id = l.party_id)))
     LEFT JOIN public.currencies cu ON ((cu.id = l.currency_id)))
  GROUP BY l.party_id, p.name, p.party_type, l.currency_id, cu.code;

create or replace view public.v_party_balances_by_branch with (security_invoker=true) as
SELECT l.party_id,
    p.name AS party_name,
    p.party_type,
    l.currency_id,
    cu.code AS currency_code,
    erp.ledger_entry_branch_id((l.source_type)::text, l.source_id) AS branch_id,
    sum(l.debit) AS total_debit,
    sum(l.credit) AS total_credit,
    sum((l.debit - l.credit)) AS balance,
    max(l.entry_date) AS last_entry_date,
    count(*) AS entries_count
   FROM ((public.party_ledger_entries l
     LEFT JOIN public.parties p ON ((p.id = l.party_id)))
     LEFT JOIN public.currencies cu ON ((cu.id = l.currency_id)))
  GROUP BY l.party_id, p.name, p.party_type, l.currency_id, cu.code, (erp.ledger_entry_branch_id((l.source_type)::text, l.source_id));

drop policy if exists pos_close_insert_v57 on public.cash_reconciliations;
drop policy if exists pos_close_update_v57 on public.cash_reconciliations;
drop policy if exists pos_close_delete_v57 on public.cash_reconciliations;
drop policy if exists pos_blind_read_v57 on public.financial_transactions;
drop policy if exists pos_blind_read_v57 on public.payments;
drop policy if exists pos_blind_read_v57 on public.cash_reconciliations;
drop policy if exists pos_blind_read_v57 on public.payment_lines;
drop policy if exists pos_blind_read_v57 on public.payment_allocations;
drop policy if exists pos_blind_read_v57 on public.journal_entries;
drop policy if exists pos_blind_read_v57 on public.journal_entry_lines;
drop policy if exists pos_blind_read_v57 on public.party_ledger_entries;
drop policy if exists pos_blind_read_v57 on public.audit_logs;

drop trigger if exists trg_pos_recon_expected_v57 on public.cash_reconciliations;
drop trigger if exists trg_pos_sale_post_v57 on public.sales;
drop trigger if exists trg_pos_draft_v57 on public.sale_items;
drop trigger if exists trg_pos_draft_v57 on public.sales;
drop trigger if exists trg_pos_ledger_lock_v57 on public.financial_transactions;
drop trigger if exists trg_pos_opening_v57 on public.pos_session_balances;
drop trigger if exists trg_pos_shift_v57 on public.pos_sessions;
drop function if exists public.pos_catalog_lookup(bigint,bigint,text,boolean,boolean,bigint,text,text,integer,bigint,bigint);
drop function if exists public.pos_catalog_facets(bigint,bigint);
drop function if exists public.pos_held_drafts(bigint);
drop function if exists public.pos_customer_search(bigint,text,integer);
drop function if exists public.pos_sale_policy(bigint);
drop function if exists public.pos_customer_context(bigint,bigint,bigint);
drop function if exists public.pos_reconciliations(bigint);
drop function if exists public.pos_close_shift(bigint,jsonb,uuid);
drop function if exists public.pos_expected_cash(bigint,jsonb,uuid,text);
drop function if exists public.pos_cash_currencies(bigint);
drop function if exists public.pos_shift_summary(bigint);
drop function if exists public.pos_reverse_reconciliation(bigint,text);
drop function if exists public.pos_checkout(bigint,uuid,jsonb,jsonb,jsonb,jsonb,numeric,boolean,jsonb);
drop function if exists public.pos_checkout_status(uuid);
drop function if exists public.pos_payment_preview(bigint,bigint,jsonb,jsonb,uuid);
drop function if exists public.pos_remaining_tender(bigint,uuid,jsonb,bigint,text);
drop function if exists public.pos_payment_accounts(bigint);
drop function if exists public.pos_refresh_draft_prices(bigint,uuid);
drop function if exists public.pos_discard_draft(bigint,uuid);
drop function if exists public.pos_read_draft(bigint,uuid);
drop function if exists public.pos_save_draft(bigint,uuid,jsonb,jsonb);
drop function if exists public.pos_open_shift(uuid,bigint,jsonb);
drop function if exists public.pos_opening_currencies(bigint);
drop function if exists erp.pos_account_has_hidden_cash(bigint);
drop function if exists erp.pos_gl_has_hidden_journal(bigint);
drop function if exists erp.pos_party_has_hidden_payment(bigint,bigint);
drop function if exists erp.pos_hide_payment_source(text,bigint);
drop function if exists erp.pos_has_uncounted_shift();
drop function if exists erp.pos_hide_uncounted(bigint);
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
-- Keep both private evidence tables and their access restrictions.
notify pgrst, 'reload schema';
commit;
