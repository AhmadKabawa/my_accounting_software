-- Drop only new wrappers; legacy printing remains untouched.
drop function public.get_product_print_data_fx(bigint[],bigint[],bigint[],timestamptz,bigint);
drop function public.get_purchase_invoice_print_data_fx(bigint,bigint[]);
drop function erp.fx_print_amount(numeric,bigint,bigint,timestamptz,bigint);
