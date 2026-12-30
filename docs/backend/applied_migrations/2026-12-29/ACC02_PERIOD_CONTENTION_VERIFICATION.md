# ACC-02 period row contention

On approved test project `mgtkjmkaydqrugvhplci`, session A (PID 1464357) held the current open period's `FOR NO KEY UPDATE` lock between 12:42:13.762571 and 12:42:35.817770 UTC without changing its status. In that interval, session B (PID 1464358) invoked the deployed `post_payment` RPC on a synthetic bank payment using simulated authenticated claims. The journal guard's attempt to acquire the period row lock returned 55P03 by 12:42:22.584295 UTC. The payment stayed a draft and no journal or financial movement existed for it. Both connections rolled back.

The [two-session fixture](tests/acc02_journal_period_lock_probe.sql) proves the shared fiscal-period guard blocks a real posting path under conflicting lock. A race that commits period close or a posting first, actual JWT, and ACC-03 independent-session reversal still need a shared disposable fixture.
