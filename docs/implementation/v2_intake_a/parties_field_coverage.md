# Field coverage — A3 parties

Source: DATA_MODEL snapshot 2026-12-02; S12/S13/S24. Planned, not implemented, REST/JWT NOT_VERIFIED.

| field | type | required | default | create | edit | list | search/filter/sort | statistics | related entity | decision |
|---|---|---|---|---|---|---|---|---|---|---|
| parties.id | bigint ID | yes | generated | — | — | hidden | stable id | — | all roles | identity only |
| parties.code | varchar(50) | no | null | — | — | — | — | — | party | internal nullable unique; no new numbering rule |
| parties.party_type | varchar(20) | yes | — | yes | yes | secondary | filter PERSON/COMPANY | — | party | constrained |
| parties.name | varchar(200) | yes | — | yes | yes | yes | search/sort | — | party | required trimmed |
| parties.phone | varchar(50) | no | null | yes | yes | yes | first search customers | — | party | no unique assumed |
| parties.whatsapp | varchar(50) | no | null | yes | yes | detail | — | — | party | contact |
| parties.email | varchar(150) | no | null | yes | yes | detail | — | — | party | contact |
| parties.address | text | no | null | yes | yes | detail | — | — | party | contact, independent of customer addresses |
| parties.is_active | bool | yes | true | default | role only | status when relevant | server filter | — | roles | no global disable affecting other role |
| suppliers.id | bigint ID | yes | generated | — | — | hidden | tie-break | — | purchase invoices | route identity |
| suppliers.party_id | bigint FK | yes | — | existing/new | immutable | name via party | server relation | — | parties | unique |
| suppliers.company_name | varchar(200) | no | null | yes | yes | yes | search/sort | — | supplier | company |
| suppliers.supplier_code | varchar(50) | no | null | yes | yes | secondary | search | — | supplier | unique |
| suppliers.payment_terms_days | int | no | 0 | yes | yes | detail | — | — | B purchases | 0..3650 under B-75; due date proposal |
| suppliers.default_currency_id | bigint FK | no | null | picker | picker | detail | — | — | currencies/B | active lookup; existing inactive visible |
| suppliers.is_active | bool | yes | true | default | toggle | yes | filter | — | B purchasing | disable role only |
| customers.id | bigint ID | yes | generated | — | — | hidden | tie-break | — | sales | route identity |
| customers.party_id | bigint FK | yes | — | existing/new | immutable | name via party | server relation | — | parties | unique |
| customers.customer_code | varchar(50) | no | null | yes | yes | secondary | search | — | customers | unique |
| customers.credit_limit | numeric(20,4) | no | null | yes* | yes* | yes* | no unsupported sort | — | credit | nonnegative exact; active currency precision; *parties.manage only |
| customers.credit_limit_currency_id | bigint FK | conditional | null | picker* | picker* | with limit* | — | — | currencies | required if limit exists; no double |
| customers.default_price_list_id | bigint FK | no | null | picker* | picker* | detail* | — | — | price_lists | read-only lookup; *parties.manage |
| customers.is_active | bool | yes | true | default | toggle* | yes | filter | — | sales | role only |
| customer_addresses.id | bigint ID | yes | generated | — | — | hidden | stable | — | addresses | identity |
| customer_addresses.customer_id | bigint FK | yes | — | saved customer | immutable | — | scoped | — | customers | must be parent |
| customer_addresses.label | varchar(50) | no | null | yes | yes | detail | — | — | address | label |
| customer_addresses.city | varchar(100) | no | null | yes | yes | detail | — | — | address | city |
| customer_addresses.address | text | yes | — | yes | yes | detail | — | — | address | required nonempty |
| customer_addresses.phone | varchar(50) | no | null | yes | yes | detail | — | — | address | contact |
| customer_addresses.is_default | bool | yes | false | yes | yes | badge | — | — | address | partial unique; at most one |
| supplier_notes.id | bigint ID | yes | generated | — | — | hidden | stable | — | supplier | identity |
| supplier_notes.supplier_id | bigint FK | yes | — | parent | immutable | — | scoped | — | supplier | must be parent |
| supplier_notes.purchase_invoice_id | bigint FK | no | null | picker | picker | reference | supplier scope | — | B purchase | only readable invoices; link pending |
| supplier_notes.type | varchar(30) | yes | — | enum | enum | yes | filter as supported | — | S24 | MISSING_ITEM/WRONG_COLOR/INVOICE_ISSUE |
| supplier_notes.note | text | yes | — | yes | yes | yes | — | — | S24 | required |
| supplier_notes.status | varchar(20) | yes | OPEN | default | resolve/reopen | badge | OPEN/RESOLVED | — | S24 | coupled with resolved_at |
| supplier_notes.created_by | uuid | no | trigger | — | — | hidden | — | — | audit | server actor |
| supplier_notes.created_at | timestamptz | yes | now | — | — | date | sort | — | audit | server time |
| supplier_notes.resolved_at | timestamptz | conditional | null | — | action timestamp | date | — | — | S24 | UTC; iff RESOLVED |
| all tables +std | audit timestamp fields | server | server | — | — | hidden except notes | — | — | audit | trigger-owned, no write |
| v_party_balances.party_id/name/type/is_customer/is_supplier | id/text/bool | read-only | server | — | — | yes | party id | — | ledger | scope by party, never synthetic |
| v_party_balances.currency_id/code | id/text | read-only | server | — | — | yes | currency | — | currencies | separate each currency |
| v_party_balances.total_debit/total_credit/balance | numeric | read-only | server | — | — | Money with direction | no local sort | server only | ledger | debit − credit, scoped; no absent-row zero |
| v_party_balances.last_entry_date | timestamptz | read-only | server | — | — | detail | — | — | ledger | server provenance |
| currencies.id/name/code/is_active/decimal_places/rounding_increment/rounding_method | lookup | read-only | server | picker | picker | label | server active search | — | finance/currencies | never write; other fields unused |
| price_lists.id/name/code/currency_id/is_active | lookup | read-only | server | picker* | picker* | label | server active search | — | pricing | never write; other fields unused |
| purchase_invoices.id/supplier_id/document number/date | lookup | read-only | server | note picker | note picker | reference | supplier scope | — | B purchasing | use actual field verified from DATA_MODEL; no other fields |

Each amount is Money(amount,currencyId), exact decimal. No balance statistics from partial pages. Existing inactive referenced currency/price list must display without silently changing it. No audit columns in writable body.
B-75 RPC target: save_party_role returns party_updated_at/role_updated_at; send expected_updated_at in each edited object, handle ERP33. Address limit 50, no deletion; default switch atomic. A-76/B-75 applied + SQL simulated, real REST/JWT pending; existing Flutter code unchanged.
