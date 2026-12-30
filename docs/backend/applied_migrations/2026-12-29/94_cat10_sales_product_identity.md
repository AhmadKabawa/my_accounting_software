# CAT-10 identities in sales document lines

## Contract

Migration 94 extends the existing v59 JSON projections.

| RPC | Affected items | Stable fields |
| --- | --- | --- |
| `get_sales_history_document(id, false)` | Sale items | `product_id`, `variant_id` |
| `get_sales_history_document(id, true)` | Posted return items | `product_id`, `variant_id` |
| `get_sale_return_context(sale_id)` | Original sale items eligible for the return form | `product_id`, `variant_id` |

Both fields are JSON integers when available. They are read from the variant
already associated with the original sale item. The original `items[].id`
remains the invoice item or posted return item ID. The return request uses
the original sale item ID. The receipt snapshot and all existing totals,
quantities, barcode lists, ordering and grants keep their existing contract.
Older payloads may omit the two fields. The UI can keep such lines separate.

## Review and verification

1. Inspect both deployed signatures with `pg_get_functiondef` before applying.
   Migration 94 requires the three item projections of v59, applies them in
   one transaction and stops on a conflicting source shape. Each lookup uses
   the primary key of the variant already in the authorized document.
2. On a disposable v59 database, capture the invoice, posted return and form
   context for a fixture with two variants of one product, plus a separate
   product with the same label. Apply the migration and compare the payloads
   after removing the two new item keys. Compare totals and original receipt.
3. Run [the fixture probe](tests/94_cat10_sales_product_identity_tests.sql) using the
   authorized actor, invoice and posted return IDs in that environment. Confirm
   `sales.view` plus branch scope on document reads, `sales.return`
   plus operating branch scope for the form, and denial for `anon`.
4. Apply the rollback script and compare the responses to the saved payloads.
   Both scripts are safe to run again on the same supported definitions.

The migration adds read fields. Beneficiary credit, new inventory endpoints
and live schema deployment are separate work.
