-- Split this file at the session B marker. Run each half in a separate connection.
-- Session A: hold an ordinary view reader until session B verifies lock contention.
begin;
set local statement_timeout = '34s';
select 1 from public.v_financial_account_balances limit 0;
select pg_backend_pid() as pid,statement_timestamp() as began_holding,pg_sleep(22),clock_timestamp() as finished_holding;
rollback;

-- Session B: start while session A is waiting.
begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '600ms';
do $blocked$
begin
  execute $candidate$create or replace view public.v_financial_account_balances with (security_invoker=true) as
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
   FROM ((financial_accounts fa
     LEFT JOIN currencies cu ON ((cu.id = fa.currency_id)))
     LEFT JOIN financial_transactions t ON ((t.financial_account_id = fa.id)))
  WHERE (NOT erp.pos_account_has_hidden_cash(fa.id))
    AND NOT (
      pg_catalog.row_security_active('public.financial_transactions'::regclass)
      AND erp.has_any_permission(ARRAY['finance.manage']::text[])
      AND NOT erp.has_any_permission(ARRAY['finance.view','accounting.view','reconcile.cash','reports.view']::text[])
    )
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;
$candidate$;
  raise exception 'View replacement did not wait for the concurrent reader';
exception when lock_not_available then
  null;
end $blocked$;
select 'VIEW_REPLACEMENT_WAITED_WITHOUT_CHANGE' as outcome,pg_backend_pid() as pid,
  transaction_timestamp() as began,clock_timestamp() as finished;
rollback;
