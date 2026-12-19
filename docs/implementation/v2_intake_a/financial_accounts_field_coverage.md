# Field coverage — finance/financial_accounts

DATA_MODEL snapshot 2026-12-02; planning before code. Standard audit columns server owned, not displayed/edited. Lookups: branches(id,code,name,is_active), currencies(id,code,name,is_active,decimal_places,rounding_increment,rounding_method), gl_accounts(id,code,name,is_postable,is_active) only needed for respective forms. No writes to lookup tables.

| field | type | required | default | create | edit | list | search/filter/sort | statistics | related entity | decision |
|---|---|---|---|---|---|---|---|---|---|---|
| financial_accounts.id | bigint | yes | generated | — | — | identity | id tie-break | — | B payments/opening | role id |
| financial_accounts.name | varchar(150) | yes | — | yes | yes | yes | search/sort | — | account | required |
| financial_accounts.type | varchar(10) | yes | — | CASH/BANK | fixed | yes | filter | — | source | CHECK source |
| financial_accounts.currency_id | FK | yes | — | derived | fixed | yes | filter | — | currencies | source only |
| financial_accounts.branch_id | FK | no | null | derived | fixed | yes | filter | — | branches | source only |
| financial_accounts.cashbox_account_id | FK | conditional | null | CASH picker | fixed | detail | — | — | cashbox_accounts | unique exact source |
| financial_accounts.bank_account_id | FK | conditional | null | BANK picker | fixed | detail | — | — | bank_accounts | unique exact source |
| financial_accounts.gl_account_id | FK | no | null | postable active picker | picker | detail | — | — | gl_accounts | unmapped warning; no invalid GL |
| financial_accounts.is_active | bool | yes | true | default | toggle | badge | filter | — | B | disable |
| v_financial_account_balances.* | view | read-only | server | — | — | cards | server scope | server | financial_transactions | financial_account_id,name,type,branch_id,currency_id/code,balance,total_in/out,last_transaction_date,is_active; no local aggregate |
