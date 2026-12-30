drop function public.deactivate_gl_account(bigint);
drop function public.gl_account_deactivation_snapshot(bigint);
drop trigger acc01_guard_gl_deactivation on public.gl_accounts;
drop trigger acc01_serialize_gl_hierarchy on public.gl_accounts;
create trigger acc01_serialize_gl_hierarchy before insert or update of parent_id,is_postable on public.gl_accounts
for each statement execute function erp.lock_gl_hierarchy_write();
drop trigger acc01_active_gl_reference on erp.deferred_expense_accruals;
drop trigger acc01_active_gl_reference on erp.salary_accruals;
drop trigger acc01_active_gl_reference on public.expense_categories;
drop trigger acc01_active_gl_reference on public.financial_accounts;
drop trigger acc01_active_gl_reference on public.gl_account_mappings;
drop trigger acc01_active_gl_reference on public.journal_entry_lines;
drop trigger acc01_active_gl_reference on public.payment_reasons;
drop trigger acc01_active_gl_reference on public.tax_rates;
drop function erp.guard_gl_account_deactivation();
drop function erp.guard_active_gl_reference();
drop function erp.require_global_gl_management();
drop function erp.gl_account_reference_counts(bigint);
notify pgrst,'reload schema';
