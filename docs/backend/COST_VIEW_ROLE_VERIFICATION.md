# Cost views — SQL role acceptance

Test project `mgtkjmkaydqrugvhplci`. The [executed SQL](applied_migrations/2026-12-29/tests/cost_view_scope_acceptance.sql) returned `16 cost view assertions passed; test rows rolled back`.

| View | Granted scope | Denied scope |
|---|---|---|
| `v_sale_items_costs` | Cost reader in the sale branch sees the sample | No cost grant, or a cost reader in the other branch, cannot see it |
| `v_purchase_items_costs` | Cost reader in the invoice branch sees the sample | No cost grant, or a cost reader in the other branch, cannot see it |
| `v_stock_movements_costs` | Cost reader in the warehouse branch sees the sample | No cost grant, or a cost reader in the other branch, cannot see it |
| `v_transfer_costs` | Cost reader in the same-branch transfer scope sees the synthetic item | No cost grant, or a cost reader in the other branch, cannot see it |

Four synthetic users exercised the actual `authenticated` database role with branch grants and simulated JWT claims. An existing test row provided the positive control for each of sales, purchases and stock movements. A same-branch transfer supplied its own item. The transaction rolled back all added rows; identity sequences may advance.

The current definer views enforce the explicit cost grant and scope in their definitions. An invoker rewrite would also inherit the underlying table grants and policies, which this test did not compare. Retain the current definitions within this evidence-only change. Test transfers with access to only one endpoint and repeat over PostgREST with real JWTs before expanding the acceptance claim. No production access or schema change.
