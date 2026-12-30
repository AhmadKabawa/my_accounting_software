do $$
declare def text := pg_get_functiondef('public.get_payroll_month_page(bigint,date,text,bigint,text,text,boolean,integer,integer)'::regprocedure);
  old_line text := 'case when accrual_id is null then 2 when remaining = 0 then 1 else 0 end as accrual_status';
begin
  if length(def) - length(replace(def, old_line, '')) <> length(old_line) then
    raise exception 'Unexpected get_payroll_month_page definition';
  end if;
  execute replace(def, old_line,
    'case when s.accrual_id is null then 2 when s.remaining = 0 then 1 else 0 end as accrual_status');
end $$;
notify pgrst, 'reload schema';
