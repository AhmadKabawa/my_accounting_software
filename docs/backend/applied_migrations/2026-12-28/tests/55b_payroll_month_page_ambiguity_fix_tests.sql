-- Structural check; behavioral coverage remains in 55_payroll_month_page_tests.sql.
BEGIN READ ONLY;
DO $$
BEGIN
  ASSERT strpos(pg_get_functiondef('public.get_payroll_month_page(bigint,date,text,bigint,text,text,boolean,integer,integer)'::regprocedure),
    'case when s.accrual_id is null then 2 when s.remaining = 0 then 1 else 0 end as accrual_status') > 0;
END $$;
ROLLBACK;
