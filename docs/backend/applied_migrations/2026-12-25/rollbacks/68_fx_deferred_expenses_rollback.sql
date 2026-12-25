-- Refuse rollback once an accrual exists. Reconcile and migrate posted history first.
do $$
begin
  if exists(select 1 from erp.deferred_expense_accruals) then
    raise exception 'Deferred expense history exists';
  end if;
end
$$;
drop function public.get_deferred_expenses(bigint,bigint);
drop function public.settle_deferred_expense(bigint,bigint,bigint,date,numeric,uuid);
drop function public.post_deferred_expense(bigint,bigint,bigint,date,numeric,text,uuid);
drop table erp.deferred_expense_settlements,erp.deferred_expense_accruals;
delete from public.gl_accounts where code='2104' and is_system;
notify pgrst,'reload schema';
