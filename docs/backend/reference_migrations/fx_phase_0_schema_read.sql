select table_name,string_agg(column_name||case when is_nullable='NO' and column_default is null and is_identity='NO' then '*' else '' end,', ' order by ordinal_position) columns
from information_schema.columns where table_schema='public' and table_name in
('money_transfers','financial_accounts','journal_entries','journal_lines','settings','currencies','payments','sales','sale_items','purchase_invoices','purchase_invoice_items','expenses','payment_allocations','exchange_rates')
group by table_name;
