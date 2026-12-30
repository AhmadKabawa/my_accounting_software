# CAT-10 cash refund drawer and replay

The [rollback-only fixture](tests/cat10_cash_refund_drawer_replay.sql) ran on approved test project `mgtkjmkaydqrugvhplci`. A synthetic actor seeded a warehouse, posted a sale and posted its payment through deployed RPCs, then opened the actor's shift. A cash refund without a session returned ERP22. A matching request with the own open session posted the return and cash payment and reduced the correct drawer by the exact paid amount. Replaying the same request returned the same response, left one posted return, and did not duplicate the cash movement.

The result was `CAT10_CASH_REFUND_DRAWER_AND_REPLAY_PASS`. SQL claims were simulated. No migration was applied. Signed actors, real lost-reply HTTP and two committed writers remain pending.
