# Field coverage — finance/cashboxes

DATA_MODEL snapshot 2026-12-02; planning before code. Standard audit columns server owned, not displayed/edited. Lookups: branches(id,code,name,is_active), currencies(id,code,name,is_active,decimal_places,rounding_increment,rounding_method), gl_accounts(id,code,name,is_postable,is_active) only needed for respective forms. No writes to lookup tables.

| field | type | required | default | create | edit | list | search/filter/sort | statistics | related entity | decision |
|---|---|---|---|---|---|---|---|---|---|---|
| cashboxes.id | bigint | yes | generated | — | — | identity | id tie-break | — | cashbox_accounts | hidden |
| cashboxes.branch_id | FK | yes | — | picker | fixed | yes | scope/filter | — | branches | source branch |
| cashboxes.name | varchar(100) | yes | — | yes | yes | yes | search/sort | — | cashbox | trim |
| cashboxes.code | varchar(50) | yes | — | yes | yes | yes | search/sort | — | cashbox | unique |
| cashboxes.is_active | bool | yes | true | default | toggle | badge | filter | — | cashbox | disable |
| cashbox_accounts.id | bigint | yes | generated | — | — | identity | id tie-break | — | financial_accounts | hidden |
| cashbox_accounts.cashbox_id | FK | yes | — | parent | fixed | context | scope | — | cashboxes | immutable parent |
| cashbox_accounts.currency_id | FK | yes | — | picker | fixed | yes | scope | — | currencies | unique per cashbox |
| cashbox_accounts.is_active | bool | yes | true | default | toggle | badge | filter | — | financial_accounts | toggle existing only |
