select p.oid::regprocedure::text as signature,pg_get_functiondef(p.oid) as definition
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('erp','public') and p.proname in
('reverse_money_transfer','reverse_expense','reverse_payment','reverse_purchase_invoice','reverse_sale','void_sale','void_purchase_invoice','post_expense','post_sale','post_purchase_invoice','post_payment_core','money_transfer_fx_guard')
order by 1;
