-- PENDING / NOT APPLIED. Review with backend owner before deploying.
-- The locked year's last day is not postable. Book on the first day of the
-- following year ONLY if an explicitly existing fiscal period is OPEN.
BEGIN;

CREATE UNIQUE INDEX ux_journal_year_close_once
  ON public.journal_entries (source_id)
  WHERE source_type = 'YEAR_CLOSE' AND source_id IS NOT NULL;

-- Whole-company closing must never operate on an RLS-truncated branch subset.
CREATE FUNCTION erp.assert_year_close_scope(p_year integer)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP16', MESSAGE = 'Authenticated actor required';
  END IF;
  PERFORM erp.require_perm(ARRAY['accounting.post']);
  IF NOT erp.is_super_admin() AND EXISTS (
    SELECT 1 FROM public.branches b WHERE NOT erp.can_access_branch(b.id, true)
  ) THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP16', MESSAGE = 'Company-wide operation scope required';
  END IF;
  IF p_year IS NULL OR p_year < 1 OR p_year > 9998 THEN
    RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'Invalid calendar year';
  END IF;
END;
$$;
REVOKE ALL ON FUNCTION erp.assert_year_close_scope(integer) FROM PUBLIC, anon, authenticated;

CREATE FUNCTION public.preview_year_closing(p_year integer)
RETURNS TABLE (gl_account_id bigint, code text, name text, account_type text, net_debit_base numeric)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  PERFORM erp.assert_year_close_scope(p_year);
  RETURN QUERY
    SELECT a.id, a.code::text, a.name::text, a.account_type::text,
           sum(l.debit_base - l.credit_base)
    FROM public.journal_entries j
    JOIN public.journal_entry_lines l ON l.journal_entry_id = j.id
    JOIN public.gl_accounts a ON a.id = l.gl_account_id
    WHERE j.entry_date >= make_date(p_year, 1, 1)
      AND j.entry_date < make_date(p_year + 1, 1, 1)
      AND j.status IN ('POSTED', 'REVERSED')
      AND j.source_type IS DISTINCT FROM 'YEAR_CLOSE'
      AND a.account_type IN ('REVENUE', 'EXPENSE')
    GROUP BY a.id, a.code, a.name, a.account_type
    HAVING sum(l.debit_base - l.credit_base) <> 0
    ORDER BY a.code, a.id;
END;
$$;

CREATE FUNCTION public.post_year_closing(p_year integer)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_date date;
  v_base bigint;
  v_retained bigint;
  v_lines jsonb := '[]'::jsonb;
  v_total numeric := 0;
  v_journal bigint;
  r record;
BEGIN
  PERFORM erp.assert_year_close_scope(p_year);
  v_date := make_date(p_year + 1, 1, 1);
  -- Serialize concurrent closing attempts and period/account edits. All work
  -- including the nested post_journal is part of one transaction.
  LOCK TABLE public.fiscal_periods, public.journal_entries,
    public.journal_entry_lines, public.gl_accounts, public.gl_account_mappings
    IN SHARE ROW EXCLUSIVE MODE;
  PERFORM erp.assert_year_close_scope(p_year);
  IF EXISTS (SELECT 1 FROM public.journal_entries
             WHERE source_type = 'YEAR_CLOSE' AND source_id = p_year) THEN
    RAISE EXCEPTION USING ERRCODE = '23505', MESSAGE = 'Year already closed';
  END IF;
  -- Every day must be covered by exactly one locked period (no overlap/gap).
  IF EXISTS (
    SELECT 1 FROM generate_series(make_date(p_year, 1, 1)::timestamp,
          (v_date - 1)::timestamp, interval '1 day') AS d(day)
    LEFT JOIN public.fiscal_periods p ON d.day::date BETWEEN p.start_date AND p.end_date
    GROUP BY d.day HAVING count(p.id) <> 1 OR count(*) FILTER (WHERE p.status = 'LOCKED') <> 1
  ) OR EXISTS (
    SELECT 1 FROM public.journal_entries WHERE status = 'DRAFT'
    AND entry_date >= make_date(p_year, 1, 1) AND entry_date < v_date
  ) THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP13', MESSAGE = 'Year must be fully locked without draft entries';
  END IF;
  IF (SELECT count(*) FROM public.fiscal_periods WHERE v_date BETWEEN start_date AND end_date) <> 1
     OR NOT EXISTS (SELECT 1 FROM public.fiscal_periods
        WHERE v_date BETWEEN start_date AND end_date AND status = 'OPEN') THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP08', MESSAGE = 'Next-year opening period must already be open';
  END IF;
  v_base := erp.base_currency_id();
  SELECT a.id INTO v_retained
  FROM public.gl_account_mappings m JOIN public.gl_accounts a ON a.id = m.gl_account_id
  WHERE m.mapping_key = 'RETAINED_EARNINGS' AND m.branch_id IS NULL
    AND a.account_type = 'EQUITY' AND a.is_postable AND a.is_active;
  IF v_retained IS NULL OR v_base IS NULL THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP22', MESSAGE = 'Active retained earnings mapping and base currency required';
  END IF;
  FOR r IN SELECT * FROM public.preview_year_closing(p_year) LOOP
    IF NOT EXISTS (SELECT 1 FROM public.gl_accounts a
       WHERE a.id = r.gl_account_id AND a.is_active AND a.is_postable) THEN
      RAISE EXCEPTION USING ERRCODE = 'ERP22', MESSAGE = 'An account with balance cannot receive a closing line';
    END IF;
    v_lines := v_lines || jsonb_build_array(erp.jl_line(
        r.gl_account_id, NULL, v_base, 1, abs(r.net_debit_base),
        r.net_debit_base > 0, abs(r.net_debit_base), 'Year closing'));
    v_total := v_total + r.net_debit_base;
  END LOOP;
  IF jsonb_array_length(v_lines) = 0 THEN
    -- No fabricated zero lines; year with no nonzero balances needs no journal.
    RAISE EXCEPTION USING ERRCODE = 'ERP22', MESSAGE = 'No nonzero income or expense balances to close';
  END IF;
  IF v_total <> 0 THEN
    v_lines := v_lines || jsonb_build_array(erp.jl_line(v_retained, NULL,
      v_base, 1, abs(v_total), v_total < 0, abs(v_total), 'Retained earnings'));
  END IF;
  v_journal := erp.post_journal(v_date, NULL, 'Year closing ' || p_year::text,
    'YEAR_CLOSE', p_year::bigint, v_lines);
  IF NOT EXISTS (SELECT 1 FROM public.journal_entries
      WHERE id = v_journal AND status = 'POSTED' AND source_type = 'YEAR_CLOSE'
        AND source_id = p_year AND branch_id IS NULL) THEN
    RAISE EXCEPTION USING ERRCODE = 'ERP22', MESSAGE = 'Closing journal was not posted';
  END IF;
  RETURN jsonb_build_object('journal_id', v_journal, 'year', p_year, 'entry_date', v_date);
END;
$$;
REVOKE ALL ON FUNCTION public.preview_year_closing(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.post_year_closing(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.preview_year_closing(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.post_year_closing(integer) TO authenticated;
COMMIT;
