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
      and pg_catalog.pg_get_viewdef(c.oid,false) = $original$ SELECT fa.id AS financial_account_id,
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
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;$original$
  ) then raise exception '121 balance view baseline changed'; end if;
  if not exists (
    select 1 from pg_catalog.pg_class c cross join pg_catalog.pg_policies p
    where c.oid='public.financial_transactions'::regclass
      and c.relrowsecurity
      and p.schemaname='public' and p.tablename='financial_transactions'
      and p.policyname='p_read' and p.cmd='SELECT'
      and p.qual = $read_policy$(( SELECT erp.has_any_permission(ARRAY['finance.view'::text, 'accounting.view'::text, 'reconcile.cash'::text, 'reports.view'::text]) AS has_any_permission) AND (EXISTS ( SELECT 1
   FROM financial_accounts a
  WHERE (a.id = financial_transactions.financial_account_id))))$read_policy$
  ) then raise exception '121 transaction policy baseline changed'; end if;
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
    AND NOT (
      pg_catalog.row_security_active('public.financial_transactions'::regclass)
      AND erp.has_any_permission(ARRAY['finance.manage']::text[])
      AND NOT erp.has_any_permission(ARRAY['finance.view','accounting.view','reconcile.cash','reports.view']::text[])
    )
  GROUP BY fa.id, fa.name, fa.type, fa.branch_id, fa.currency_id, cu.code, fa.is_active;
commit;
