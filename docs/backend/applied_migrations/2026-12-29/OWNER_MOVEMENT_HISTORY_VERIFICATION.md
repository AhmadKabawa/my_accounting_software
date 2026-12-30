# O-B7 Owner movement history

Flutter currently pages `payments` by `payment_date DESC,id DESC` for the owner's party and the two owner movement types. It already embeds reason, line currency and account name. The [rollback-only SQL fixture](tests/owner_movement_paging_scope.sql) ran on `mgtkjmkaydqrugvhplci`. It confirmed stable order for equal dates across adjacent pages, authorized reason and amount/currency/account fields, a posted reversal, and branch isolation. An owner-only actor could view the owner but had no payment history permission. A holder of owner and sales view could read the line with the account label withheld by existing account RLS.

The result was `OWNER_MOVEMENT_PAGING_AND_SCOPE_PASS`. The probe used simulated claims. PostgREST embedding, signed-role behavior and actual Flutter pagination remain operational acceptance. No new data contract or aggregate was added.
