-- Revert this proposal's read APIs. Existing documents and journals are retained.
begin;
drop function if exists public.get_sale_return_context(bigint);
drop function if exists public.get_sales_history_document(bigint,boolean);
drop function if exists public.get_sales_history_options(jsonb);
drop function if exists public.get_sales_history(jsonb);
drop function if exists erp.sales_history_items(bigint);
drop function if exists erp.sales_history_rows(boolean,boolean);
commit;
