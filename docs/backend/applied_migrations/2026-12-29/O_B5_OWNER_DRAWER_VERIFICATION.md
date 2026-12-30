# O-B5 owner cash drawer evidence

On approved test project `mgtkjmkaydqrugvhplci`, the [rollback-only fixture](tests/o_b5_owner_cash_drawer_probe.sql) opened two cashier shifts on a shared terminal. The owner contribution posted through the public payment RPC with a cash movement and no POS session. Both drawers' expected balances stayed unchanged. Its public reversal also produced an unlinked cash movement. The fixture returned `OWNER_CASH_UNLINKED_FROM_OPEN_DRAWERS_REPRODUCED` and rolled back. Claims were simulated.

The deployed ledger trigger handles cash transfers and selected payment types; unlinked original owner payments are outside its attribution branch. Keep owner bank movements separate. A future fix must match the exact cash account, current actor and operating branch, reject ambiguous POS-mapped cash with stable details, and carry the original shift into reversals where still open. Test shared drawers, replay, ledger count and actual signed REST before installation.
