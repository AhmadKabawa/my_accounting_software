# Stock adjustment conflict SQLSTATE 120

The test definitions for save and post used an implicit `P0001`. The [candidate](120_stock_adjustment_conflict_sqlstate.sql) specifies `ERP22` for stale draft revision and `STOCK_CHANGED`. It preserves the existing message and details: `STOCK_ADJUSTMENT_VERSION_CONFLICT` for stale edits and JSON `variant_ids` for posting conflicts. The [rollback](120_stock_adjustment_conflict_sqlstate_rollback.sql) restores both exact definitions. Existing grants and accounting logic are unchanged.

On test project `mgtkjmkaydqrugvhplci`, the [synthetic warehouse test](120_stock_adjustment_conflict_sqlstate_tests.sql) passed with `P0001` on the baseline and with `ERP22` after applying the candidate in a separate rollback-only transaction. It exercised replay of the same draft UUID, stale revision, a valid edit, and post rejection after adjusting the balance in the synthetic warehouse. The candidate and rollback guards were also executed together in a separate transaction that ended in rollback. No migration was registered.

Flutter currently uses the preserved details and message for these cases. Update its regression fixture for the new SQLSTATE after acceptance. Concurrency and real HTTP/JWT remain open before test-project installation. No production operation.
