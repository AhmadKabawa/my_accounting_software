# Field coverage — finance/banks

DATA_MODEL snapshot 2026-12-02; planning before code. Standard audit columns server owned, not displayed/edited. Lookups: branches(id,code,name,is_active), currencies(id,code,name,is_active,decimal_places,rounding_increment,rounding_method), gl_accounts(id,code,name,is_postable,is_active) only needed for respective forms. No writes to lookup tables.

| field | type | required | default | create | edit | list | search/filter/sort | statistics | related entity | decision |
|---|---|---|---|---|---|---|---|---|---|---|
| banks.id | bigint | yes | generated | — | — | identity | id tie-break | — | bank_accounts | hidden |
| banks.name | varchar(150) | yes | — | yes | yes | yes | search/sort | — | bank | required trim |
| banks.code | varchar(50) | no | null | yes | yes | yes | search/sort | — | bank | unique optional |
| banks.is_active | bool | yes | true | default | toggle | badge | filter | — | bank | disable not delete |
| bank_accounts.id | bigint | yes | generated | — | — | identity | id tie-break | — | financial_accounts | hidden |
| bank_accounts.bank_id | FK | yes | — | parent | fixed | context | scope | — | banks | parent |
| bank_accounts.branch_id | FK | no | null | picker | fixed | branch | filter | — | branches | null global; operate when set |
| bank_accounts.currency_id | FK | yes | — | picker | fixed | yes | filter if supported | — | currencies | source currency immutable |
| bank_accounts.account_name | varchar(150) | yes | — | yes | yes | yes | search/sort | — | account | required |
| bank_accounts.account_number | varchar(100) | no | null | yes | yes | yes | search/sort | — | bank | unique per bank |
| bank_accounts.is_active | bool | yes | true | default | toggle | badge | filter | — | financial_accounts | disable only |
