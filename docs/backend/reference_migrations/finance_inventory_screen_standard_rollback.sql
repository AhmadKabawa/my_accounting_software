begin;
drop function public.payment_voucher_list_summary(bigint,timestamptz,timestamptz,text,text,bigint,bigint,text);
drop function public.expense_list_summary(bigint,timestamptz,timestamptz,bigint,bigint,text,text);
-- Preserve category choices if the new metadata has been used.
do $$
begin
  if exists (
    select from public.expense_categories
    where payee_kind <> 'ANY' or default_financial_account_id is not null
  ) then
    raise exception 'Export and clear saved category preferences before rollback';
  end if;
end;
$$;
alter table public.expense_categories
  drop constraint expense_categories_payee_kind_check,
  drop column default_financial_account_id,
  drop column payee_kind;
notify pgrst, 'reload schema';
commit;
