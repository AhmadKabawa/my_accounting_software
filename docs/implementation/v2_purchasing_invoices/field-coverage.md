# Field coverage — Purchase invoices

Feature: purchasing/invoices
DATA_MODEL: vscode, snapshot 2026-12-02 + development log through CAT-02.

| field | type | required/default | create/edit | list/details | search/filter/sort | statistics | related entity | display decision |
|---|---|---|---|---|---|---|---|---|

### purchase_invoices
| id | bigint | generated | no | yes | exact numeric id | — | invoice items/payments | read-only local identifier |
| supplier_id | bigint | required | selector | supplier label | filter | — | suppliers | active, no quick create |
| branch_id | bigint | required | selector | label | filter | — | branches | can operate |
| currency_id | bigint | required | selector | code with amount | — | — | currencies | supplier default |
| exchange_rate | numeric(20,8) | 1, >0 | effective approved rate | yes | — | — | exchange_rates | source/date shown |
| invoice_number | varchar(100) | nullable, unique per supplier | external supplier number | yes | search/sort | — | supplier | not an internal editable number |
| invoice_date | date | required | date picker | yes | range/sort | — | period | document date |
| due_date | date | nullable | date picker | yes | sort | — | supplier terms | default from terms |
| subtotal | numeric(20,4) | 0 | preview only | yes | — | — | currency | net sum round(qty × unit_cost,4) − item.discount |
| discount | numeric(20,4) | 0 | editable | yes | — | — | currency | header discount only (excludes line discounts) |
| tax | numeric(20,4) | 0 | preview only | yes | — | — | currency | tax total |
| total_amount | numeric(20,4) | required | preview only | yes | sort | — | currency | invoice total |
| total_base | numeric(20,4) | 0 | preview only | yes | — | — | currency | base equivalent, authoritative server |
| doc_status | varchar(20) | DRAFT | not editable | chip | filter | — | RPC | no direct transition |
| payment_status | varchar(20) | UNPAID | not editable | chip | filter | — | payments | server |
| notes | text | nullable | yes | detail | — | — | — | optional notes |
| created_by/created_at/updated_at/posted_at | uuid/timestamp | server | no | posted_at detail | — | — | user | audit metadata not editable |

### purchase_invoice_items
| id | bigint | generated | internal identity | no | — | — | — | preserve for update |
| purchase_invoice_id | bigint | required | implicit | no | — | — | invoice | parent |
| variant_id | bigint | required | selector | label/SKU | search | — | product_variants | active |
| warehouse_id | bigint | required | selector | label | — | — | warehouse | I-11 |
| quantity | numeric(20,4) | required >0 | matrix/editor | yes | — | — | stock | positive |
| unit_cost | numeric(20,4) | required | matrix/editor | yes | — | — | currency | positive by I-04 |
| discount | numeric(20,4) | 0 | enable after Flutter fix/tests | yes | — | — | currency | B-73 contract confirmed; subtract once from line |
| tax_rate_id | bigint | nullable | source-defined | detail | — | — | tax_rates | optional |
| tax_amount | numeric(20,4) | 0 | preview | yes | — | — | currency | server definitive |
| total_cost | numeric(20,4) | required | preview | yes | — | — | currency | after post: net line + tax; inventory cost from stock_movements.unit_cost |
| notes | text | nullable | yes | detail | — | — | — | optional |
| created_at/updated_at | timestamp | server | no | no | — | — | — | technical |
