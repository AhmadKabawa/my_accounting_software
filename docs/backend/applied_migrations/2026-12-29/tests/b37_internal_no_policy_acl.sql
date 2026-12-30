-- Read-only catalog probe. Approved test project only.
select r.role, count(*) as inspected,
 count(*) filter(where has_table_privilege(r.role,c.oid,'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
   or has_any_column_privilege(r.role,c.oid,'SELECT, INSERT, UPDATE, REFERENCES')) as directly_privileged,
 count(*) filter(where c.relrowsecurity and not exists(select 1 from pg_policy p where p.polrelid=c.oid)) as rls_without_policy
from pg_class c join pg_namespace n on n.oid=c.relnamespace
cross join (values ('anon'),('authenticated')) r(role)
where n.nspname='erp' and c.relname in ('category_tree_write_lock','deferred_expense_accruals','deferred_expense_settlements','employee_create_requests','employee_salary_terms','fx_period_revaluations','gl_hierarchy_write_lock','opening_readiness_signoffs','payroll_movements','pos_checkout_requests','pos_collection_requests','pos_count_attempts','product_model_code_counters','product_reorder_revisions','purchase_return_refund_drafts','reorder_policy_requests','salary_accruals','sales_return_requests','variant_sku_counters')
group by r.role order by r.role;
