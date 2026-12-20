# Field coverage — Payment vouchers

Feature: finance/payments
DATA_MODEL: vscode, snapshot 2026-12-02 + development log through CAT-02.

| field | type | required/default | create/edit | list/details | search/filter/sort | statistics | related entity | display decision |
|---|---|---|---|---|---|---|---|---|

### payments
| id | bigint | generated | no | yes | exact id | — | lines/allocations | read-only; no payment_number |
| party_id | bigint | required in B | select | label | filter | — | parties | supplier/customer |
| branch_id | bigint | required | select | label | filter | — | branches | scope |
| pos_session_id | bigint | nullable | no | no | — | — | POS | outside B |
| payment_type | varchar(30) | required | select | chip | filter | — | party | B types only |
| payment_context | varchar(30) | REGULAR_PAYMENT | select/derived | detail | — | — | purchase | only B contexts |
| reason_id | bigint | nullable/required by ERP17 | select | detail | — | — | payment_reasons | active matching type |
| status | varchar(20) | DRAFT (B-71 applied) | DRAFT insert only | chip | filter | — | RPC | no transition via table |
| payment_date | timestamp | required | date | yes | range/sort | — | period | document date |
| reference_number | varchar(100) | nullable | optional external ref | yes | search | — | — | not auto-number |
| reversal_of_payment_id | bigint | nullable | no | detail | — | — | payment | RPC only |
| notes | text | nullable | yes | detail | — | — | — | optional |
| created_by/created_at/updated_at | uuid/timestamp | server | no | no | — | — | users | audit |

### payment_lines
| id | bigint | generated | identity | no | — | — | allocation | preserve updates |
| payment_id | bigint | required | implicit | no | — | — | payment | parent |
| financial_account_id | bigint | required | select | label | filter | — | financial_accounts | active |
| currency_id | bigint | required | account currency | yes | — | — | currencies | currency guard |
| amount | numeric(20,4) | required >0 | yes | yes | — | — | money | positive |
| direction | varchar(3) | required | derived | yes | — | — | payment type | IN/OUT |
| line_type | varchar(30) | PAYMENT | derived | yes | — | — | payment type | refund vs payment |
| parent_line_id | bigint | nullable | no | detail | — | — | line | change given outside scope |
| payment_method | varchar(30) | CASH | select | yes | — | — | account | methods from model |
| exchange_rate | numeric(20,8) | nullable >0 | approved FX | yes | — | — | currency | source/date |
| reference_number | varchar(100) | nullable | yes | detail | — | — | — | external |
| notes | text | nullable | yes | detail | — | — | — | optional |
| created_at/updated_at | timestamp | server | no | no | — | — | — | audit |

### payment_allocations
| id | bigint | generated | identity | no | — | — | payment | preserve |
| payment_id | bigint | required | implicit | no | — | — | payment | parent |
| payment_line_id | bigint | nullable | selected line | detail | — | — | payment_lines | source line |
| parent_allocation_id | bigint | nullable | no direct creation | detail | — | — | advance | RPC only |
| party_id | bigint | nullable | derived | detail | — | — | parties | advance requires party |
| sale_id/purchase_invoice_id/sales_return_id/purchase_return_id | bigint | one or none based on type | select document | detail | — | — | open documents/returns | one doc, advance none |
| debt_currency_id/source_currency_id | bigint | required | derived | yes | — | — | currencies | preserve both |
| settled_amount/source_amount | numeric(20,4) | required >0 | allocation editor | yes | — | — | currency | rounding / no overpayment |
| exchange_rate | numeric(20,8) | nullable >0 | explicit FX if unlike | yes | — | — | rates | N-14 |
| allocation_type | varchar(25) | required | derived | yes | — | — | debt/advance/refund | advance application RPC only |
| notes | text | nullable | optional | detail | — | — | — | not required |
| created_at/updated_at | timestamp | server | no | no | — | — | — | audit |
