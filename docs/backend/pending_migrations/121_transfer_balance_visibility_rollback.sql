begin;
set local search_path = pg_catalog, public;
set local lock_timeout = '4s';
do $guard$
begin
  if not exists (
    select 1 from pg_catalog.pg_class c
    where c.oid='public.v_financial_account_balances'::regclass
      and c.reloptions = array['security_invoker=true']
      and c.relacl::text = '{postgres=arwdDxtm/postgres,authenticated=arwdDxtm/postgres,service_role=arwdDxtm/postgres}'
      and pg_catalog.pg_get_viewdef(c.oid,false) = $candidate$ SELECT fa.id AS financial_account_id,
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
  WHERE ((NOT erp.pos_account_has_hidden_cash(fa.id)) AND (NOT (row_security_active(('financial_transactions'::regclass)::oid) AND erp.has_any_permission(ARRAY['finance.manage'::text]) AND (NOT erp.has_any_permission(ARRAY['finance.view'::text, 'accounting.view'::text, 'reconcile.cash'::text, 'reports.view'::text])))))
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;$candidate$
  ) then raise exception '121 rollback candidate view changed'; end if;
end $guard$;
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
   FROM ((financial_accounts fa
     LEFT JOIN currencies cu ON ((cu.id = fa.currency_id)))
     LEFT JOIN financial_transactions t ON ((t.financial_account_id = fa.id)))
  WHERE (NOT erp.pos_account_has_hidden_cash(fa.id))
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;
commit;
