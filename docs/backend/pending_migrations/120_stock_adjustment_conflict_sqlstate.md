# Stock adjustment conflict SQLSTATE 120

The test definitions for save and post used an implicit `P0001`. The [candidate](120_stock_adjustment_conflict_sqlstate.sql) specifies `ERP22` for stale draft revision and `STOCK_CHANGED`. It preserves the existing message and details: `STOCK_ADJUSTMENT_VERSION_CONFLICT` for stale edits and JSON `variant_ids` for posting conflicts. The [rollback](120_stock_adjustment_conflict_sqlstate_rollback.sql) restores both exact definitions. Existing grants and accounting logic are unchanged.

On test project `mgtkjmkaydqrugvhplci`, the [synthetic warehouse test](120_stock_adjustment_conflict_sqlstate_tests.sql) passed with `P0001` on the baseline and with `ERP22` after applying the candidate in a separate rollback-only transaction. It exercised replay of the same draft UUID, stale revision, a valid edit, and post rejection after adjusting the balance in the synthetic warehouse. The candidate and rollback guards were also executed together in a separate transaction that ended in rollback. No migration was registered.

Flutter currently uses the preserved details and message for these cases. Update its regression fixture for the new SQLSTATE after acceptance. Concurrent business posting and real HTTP/JWT remain open before test-project installation. No production operation.

## Independent-session draft contention

On 2026-12-30, connection A (PID 1461101) held the synthetic draft UUID's exact advisory lock from 12:10:11.941081 to 12:10:33.955419 UTC. In an overlapping rollback-only transaction, connection B (PID 1461325) loaded the exact candidate and called `save_stock_adjustment` with simulated authenticated claims. The expected 55P03 was recorded at 12:10:23.827403 UTC. No draft existed for the contended request. A new rollback-only attempt with that same UUID after lock release passed the existing retry, stale edit and stock-change assertions. Both runs used the approved test project. This covers [controlled request contention](120_stock_adjustment_conflict_sqlstate_contention.sql); a concurrent stock write versus posting, true user tokens and REST remain pending.
