-- Pending owner approval; no live application. Read-only D1 reports.
BEGIN;

-- Existing POS/user RLS hides cashier identity for report-only roles.
-- This helper exposes only the identity for an authorized posted sale, never
-- the session itself, payment data, a balance, an email or a user directory.
CREATE FUNCTION erp.d1_cashier_for_sale(p_sale_id bigint)
RETURNS TABLE(cashier_id uuid, cashier_name text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT ps.cashier_user_id, u.username::text
  FROM public.sales s
  JOIN public.pos_sessions ps ON ps.id = s.pos_session_id
  JOIN public.pos_terminals pt ON pt.id = ps.pos_terminal_id AND pt.branch_id = s.branch_id
  LEFT JOIN public.users u ON u.id = ps.cashier_user_id
  WHERE s.id = p_sale_id AND s.doc_status = 'POSTED'
    AND auth.uid() IS NOT NULL AND erp.has_permission('reports.view')
    AND erp.can_access_branch(s.branch_id, false);
$$;
REVOKE ALL ON FUNCTION erp.d1_cashier_for_sale(bigint) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION erp.d1_cashier_for_sale(bigint) TO authenticated;

CREATE FUNCTION public.get_d1_report(
  p_report text, p_from date, p_through date, p_branch_id bigint,
  p_warehouse_id bigint, p_cashier text, p_search text, p_page integer, p_page_size integer,
  p_sort text, p_ascending boolean
) RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path = ''
AS $$
DECLARE
  v_result jsonb;
  v_tz text := coalesce(erp.get_setting('TIMEZONE'), 'Asia/Damascus');
  v_start timestamptz;
  v_end timestamptz;
BEGIN
  IF auth.uid() IS NULL OR erp.has_permission('reports.view') IS NOT TRUE THEN
    RAISE EXCEPTION 'report access denied' USING ERRCODE = '42501';
  END IF;
  IF p_report IN ('valuation', 'profit') AND erp.has_permission('costs.view') IS NOT TRUE THEN
    RAISE EXCEPTION 'cost report access denied' USING ERRCODE = '42501';
  END IF;
  IF p_report IS NULL OR p_report NOT IN ('sales', 'valuation', 'profit')
    OR p_page IS NULL OR p_page < 1 OR p_page_size IS NULL
    OR p_page_size NOT BETWEEN 1 AND 100 OR p_sort IS NULL
    OR p_sort NOT IN ('dimension','currency') OR p_ascending IS NULL
    OR length(coalesce(p_search,'')) > 100 OR length(coalesce(p_cashier,'')) > 100
    OR (p_report <> 'valuation' AND
      (p_from IS NULL OR p_through IS NULL OR p_from > p_through OR p_through - p_from > 366
        OR p_warehouse_id IS NOT NULL))
    OR (p_report = 'valuation' AND (p_from IS NOT NULL OR p_through IS NOT NULL OR trim(coalesce(p_cashier,'')) <> '')) THEN
    RAISE EXCEPTION 'invalid report filter' USING ERRCODE = '22023';
  END IF;
  IF p_branch_id IS NOT NULL AND erp.can_access_branch(p_branch_id, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'branch access denied' USING ERRCODE = '42501';
  END IF;
  IF p_warehouse_id IS NOT NULL AND erp.can_access_warehouse(p_warehouse_id, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'warehouse access denied' USING ERRCODE = '42501';
  END IF;

  v_start := p_from::timestamp AT TIME ZONE v_tz;
  v_end := (p_through + 1)::timestamp AT TIME ZONE v_tz;

  WITH event_sales AS (
    SELECT s.id, s.branch_id, s.currency_id, erp.local_date(s.sale_date) AS day,
           s.total_amount - s.tax - s.rounding_amount AS revenue
    FROM public.sales s
    WHERE p_report IN ('sales','profit') AND s.doc_status = 'POSTED'
      AND erp.can_access_branch(s.branch_id, false)
      AND (p_branch_id IS NULL OR s.branch_id = p_branch_id)
      AND s.sale_date >= v_start AND s.sale_date < v_end
  ), event_returns AS (
    SELECT r.id, r.sale_id, r.branch_id, r.currency_id,
           erp.local_date(r.return_date) AS day
    FROM public.sales_returns r
    WHERE p_report IN ('sales','profit') AND r.status = 'POSTED'
      AND erp.can_access_branch(r.branch_id, false)
      AND (p_branch_id IS NULL OR r.branch_id = p_branch_id)
      AND r.return_date >= v_start AND r.return_date < v_end
  ), events AS (
    SELECT s.day, s.branch_id, s.currency_id, c.cashier_id, c.cashier_name,
           s.revenue AS gross, 0::numeric AS refunds,
           CASE WHEN p_report = 'profit' THEN costs.amount ELSE 0::numeric END AS cost,
           (s.revenue IS NULL) AS revenue_missing,
           (p_report = 'profit' AND coalesce(costs.missing,true)) AS cost_missing
    FROM event_sales s
    LEFT JOIN LATERAL erp.d1_cashier_for_sale(s.id) c ON true
    LEFT JOIN LATERAL (
      SELECT sum(i.quantity * v.unit_cost) AS amount,
        count(*) = 0 OR bool_or(v.unit_cost IS NULL OR v.unit_cost_currency_id IS DISTINCT FROM s.currency_id) AS missing
      FROM public.sale_items i
      LEFT JOIN public.v_sale_items_costs v ON v.id = i.id
      WHERE p_report = 'profit' AND i.sale_id = s.id
    ) costs ON p_report = 'profit'
    UNION ALL
    SELECT r.day, r.branch_id, r.currency_id, c.cashier_id, c.cashier_name,
           0::numeric, refunds.amount,
           CASE WHEN p_report = 'profit' THEN -coalesce(refunds.restock_cost,0) ELSE 0::numeric END,
           refunds.tax_missing, (p_report = 'profit' AND refunds.cost_missing)
    FROM event_returns r
    LEFT JOIN LATERAL erp.d1_cashier_for_sale(r.sale_id) c ON true
    CROSS JOIN LATERAL (
      SELECT sum(i.total_refund - i.refund_tax_amount) AS amount,
        count(*) = 0 OR bool_or(i.total_refund IS NULL OR i.refund_tax_amount IS NULL) AS tax_missing,
        sum(CASE WHEN i.restock THEN i.quantity * v.unit_cost ELSE 0 END) AS restock_cost,
        coalesce(bool_or(i.restock AND
          (v.unit_cost IS NULL OR v.unit_cost_currency_id IS DISTINCT FROM r.currency_id)),false) AS cost_missing
      FROM public.sales_return_items i
      LEFT JOIN public.v_sale_items_costs v ON p_report = 'profit' AND i.restock AND v.id = i.sale_item_id
      WHERE i.sales_return_id = r.id
    ) refunds
  ), sales_groups AS (
    SELECT e.day, e.branch_id, NULL::bigint AS warehouse_id,
           e.cashier_id, max(e.cashier_name) AS cashier_name, e.currency_id,
           CASE WHEN count(*) FILTER (WHERE e.gross IS NULL) = 0 THEN sum(e.gross) END AS gross,
           CASE WHEN count(*) FILTER (WHERE e.refunds IS NULL) = 0
                  AND NOT bool_or(e.revenue_missing) THEN sum(e.refunds) END AS refunds,
           CASE WHEN NOT bool_or(e.revenue_missing) THEN sum(e.gross - e.refunds) END AS net,
           CASE WHEN p_report = 'profit' AND NOT bool_or(e.cost_missing) THEN sum(e.cost) END AS cost,
           CASE WHEN p_report = 'profit' AND NOT bool_or(e.revenue_missing OR e.cost_missing) THEN sum(e.gross - e.refunds - e.cost) END AS profit,
           NULL::numeric AS valuation,
           count(*) FILTER (WHERE e.revenue_missing OR e.cost_missing) AS incomplete
    FROM events e
    GROUP BY e.day, e.branch_id, e.cashier_id, e.currency_id
  ), valuation_groups AS (
    SELECT NULL::date AS day, w.branch_id, w.id AS warehouse_id,
           NULL::uuid AS cashier_id, NULL::text AS cashier_name, vc.currency_id,
           NULL::numeric AS gross, NULL::numeric AS refunds, NULL::numeric AS net,
           NULL::numeric AS cost, NULL::numeric AS profit,
           CASE WHEN count(*) FILTER (WHERE vc.average_cost IS NULL OR vc.currency_id IS NULL) = 0
             THEN sum(ib.quantity_on_hand * vc.average_cost) END AS valuation,
           count(*) FILTER (WHERE vc.average_cost IS NULL OR vc.currency_id IS NULL) AS incomplete
    FROM public.inventory_balances ib
    JOIN public.warehouses w ON w.id = ib.warehouse_id
    LEFT JOIN public.variant_costs vc ON vc.variant_id = ib.variant_id
    WHERE p_report = 'valuation' AND ib.quantity_on_hand <> 0
      AND erp.can_access_warehouse(w.id, false)
      AND (w.branch_id IS NULL OR erp.can_access_branch(w.branch_id, false))
      AND (p_branch_id IS NULL OR w.branch_id = p_branch_id)
      AND (p_warehouse_id IS NULL OR w.id = p_warehouse_id)
    GROUP BY w.id, w.branch_id, vc.currency_id
  ), grouped AS (
    SELECT * FROM sales_groups UNION ALL SELECT * FROM valuation_groups
  ), named AS (
    SELECT g.*, b.name::text AS branch_name, w.name::text AS warehouse_name,
           cu.code::text AS currency_code,
           coalesce(w.name::text,b.name::text,'') AS dimension
    FROM grouped g
    LEFT JOIN public.branches b ON b.id = g.branch_id
    LEFT JOIN public.warehouses w ON w.id = g.warehouse_id
    LEFT JOIN public.currencies cu ON cu.id = g.currency_id
    WHERE (trim(coalesce(p_cashier,'')) = '' OR lower(g.cashier_id::text) = lower(trim(p_cashier))
      OR lower(g.cashier_name) = lower(trim(p_cashier)))
      AND (strpos(lower(concat_ws(' ', b.name, w.name, g.cashier_name,
      g.cashier_id, cu.code, g.branch_id, g.warehouse_id)), lower(trim(coalesce(p_search,'')))) > 0
      OR trim(coalesce(p_search,'')) = '')
  ), ordered AS (
    SELECT n.*, row_number() OVER (ORDER BY
      CASE WHEN p_sort = 'dimension' AND p_ascending THEN n.dimension END ASC NULLS LAST,
      CASE WHEN p_sort = 'dimension' AND NOT p_ascending THEN n.dimension END DESC NULLS LAST,
      CASE WHEN p_sort = 'currency' AND p_ascending THEN n.currency_code END ASC NULLS LAST,
      CASE WHEN p_sort = 'currency' AND NOT p_ascending THEN n.currency_code END DESC NULLS LAST,
      n.day DESC NULLS LAST, n.branch_id NULLS LAST, n.warehouse_id NULLS LAST,
      n.cashier_id NULLS LAST, n.currency_id NULLS LAST) AS ordinal
    FROM named n
  )
  SELECT jsonb_build_object(
    'total_count', (SELECT count(*) FROM named),
    'incomplete_count', (SELECT count(*) FROM named WHERE incomplete > 0),
    'rows', coalesce((SELECT jsonb_agg(jsonb_build_object(
      'day', day, 'branch_id', branch_id, 'branch_name', branch_name,
      'warehouse_id', warehouse_id, 'warehouse_name', warehouse_name,
      'cashier_id', cashier_id, 'cashier_name', cashier_name,
      'currency_id', currency_id, 'currency_code', currency_code,
      'gross', gross::text, 'refunds', refunds::text, 'net', net::text,
      'cost', cost::text, 'profit', profit::text, 'valuation', valuation::text,
      'incomplete', incomplete) ORDER BY ordinal)
      FROM ordered WHERE ordinal > (p_page::bigint - 1) * p_page_size
        AND ordinal <= p_page::bigint * p_page_size), '[]'::jsonb)
  ) INTO v_result;
  RETURN v_result;
END;
$$;

REVOKE ALL ON FUNCTION public.get_d1_report(text,date,date,bigint,bigint,text,text,integer,integer,text,boolean) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.get_d1_report(text,date,date,bigint,bigint,text,text,integer,integer,text,boolean) TO authenticated;
COMMIT;
