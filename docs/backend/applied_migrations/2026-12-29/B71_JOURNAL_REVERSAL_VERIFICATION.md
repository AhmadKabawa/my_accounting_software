# B-71 journal lines and ACC-03 reversal

On approved test project `mgtkjmkaydqrugvhplci`, the [fixture](tests/b71_journal_line_reversal_probe.sql) seeded a balanced standalone posted journal in a rollback-only transaction. A branch-scoped accounting actor tried an ordinary journal-line edit and got ERP03. An accounting actor in another branch tried the public reversal RPC and got ERP16. The scoped actor invoked `reverse_journal_entry` and replayed the request. Both successful requests returned the same reversal ID, and exactly one inverse balanced journal existed.

The result was `B71_JOURNAL_LOCK_AND_ACC03_REVERSAL_PASS`. PostgreSQL used simulated user claims. The two replay calls ran in one session. Two independent reversal calls against a shared committed fixture, period-close versus posting, and signed PostgREST remain open. B-71 now has SQL evidence for purchasing invoice, owner payment and posted journal line protection.
