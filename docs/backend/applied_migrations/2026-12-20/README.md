# B2 Backend follow-up — 2026-12-20

**Project:** `test vaude store with claude`  
**Project ref:** `mgtkjmkaydqrugvhplci`  
**Status:** applied to the test project and inspected read-only after application; no production claim.

## Migration versions confirmed in `supabase_migrations.schema_migrations`

| Version | Name | Scope |
|---|---|---|
| `20261220223606` | `b2_purchase_invoice_atomic_save_and_guards` | Atomic purchase-invoice draft RPC, opening-stock positive-cost rule, and purchase-item warehouse guard |
| `20261220223616` | `b2_fix_save_draft_keep_new_items` | Follow-up correction for retaining newly inserted item IDs during reconciliation |
| `20261220223742` | `b71_harden_protect_posted_children_invoker` | Require both effective postgres role and trusted system context when editing posted-document children |

## Archived SQL

- [Deployed definitions snapshot](migrations/b2_backend_contract_deployed_snapshot.sql)

The SQL file is a **post-application snapshot** extracted from `pg_get_functiondef` and `pg_get_triggerdef` on the live test project. It is not represented as the byte-for-byte original migration payload. It records the current deployed definitions for:

- `public.save_purchase_invoice_draft(bigint, jsonb, jsonb)`
- `public.post_opening_stock(bigint, timestamptz, jsonb)`
- `erp.guard_purchase_item_warehouse()`
- `erp.protect_posted_children()`
- `purchase_invoice_items.trg_guard_item_warehouse`

## Verification boundary

- The reported SQL acceptance scripts were run inside rollback-only transactions; the final script's typing slip was corrected and rerun.
- The purchase-invoice warehouse guard and posted-child guard were rechecked on the purchase-invoice path.
- The child-protection function is attached to nine child tables; the other eight posting paths still need dedicated acceptance checks.
- No signed-JWT HTTP/PostgREST request was sent during this follow-up.
- Payment retry after invoice posting was not tested.
- This archive does not authorize applying these changes to production.
