-- Live test-only 55b happy path exercises status sort with qualified s.accrual_id.
begin;
set local role authenticated;
select set_config('request.jwt.claims','{"sub":"e509914b-a309-4da1-8dab-210860c32e35","role":"authenticated"}',true);
do $$ declare b bigint; result jsonb; begin
 select id into b from public.branches where is_active and erp.can_access_branch(id) order by id limit 1;
 assert b is not null;
 result := public.get_payroll_month_page(b,date '2026-12-01','',null,'all','status',true,1,25);
 assert result is not null;
end $$;
rollback;
