# CAT-10 test migration archive

| Version | Registered name | SQL |
|---|---|---|
| 20261229191923 | cat10_94_sales_product_identity | [Registered statement](migrations/94_cat10_sales_product_identity.sql) |
| 20261229191938 | cat10_95_inventory_product_balances | [Registered statement](migrations/95_cat10_inventory_product_balances.sql) |
| 20261229192126 | cat10_116_sales_return_customer | [Registered statement](migrations/116_cat10_sales_return_customer.sql) |
| 20261229192227 | cat10_117_product_reorder_policy | [Registered statement](migrations/117_cat10_product_reorder_policy.sql) |

The `migrations/` files are exact test ledger statements. `source/` preserves the previous repository representations. The archived test and rollback files are evidence, not instructions to run on production. CAT-10 94/95 are distinct from PUR-04 94 and B-37 95.

The test ledger has no 114 entry. The current `main` and `feat/adm-users-roles@79e283b0` trees contain no 114 migration file. The reason for the numbering gap is undocumented in the inspected evidence. ADM atomic save is registered as 115.
