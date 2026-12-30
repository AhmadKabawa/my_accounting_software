# Backend closeout execution plan

Target: test project `mgtkjmkaydqrugvhplci`. Keep application code and production unchanged. Use separate commits and verify each merge tree with CI.

1. Archive and cost-view evidence: #385 and #386 passed CI and are integrated. #388 promotes that verified tree to main.
2. Complete the security inventory: synchronize #387 with integration, rerun CI, merge to integration and then promote the verified tree. Confirm unresolved RPC consumers, test authorized and denied actors with real JWTs, and record the leaked-password setting separately.
3. Recover prior definitions and ACLs for rollback rehearsals. Keep rollbacks that require DROP blocked under the current constraint. Do not reapply installed migrations.
4. Rebase owner migration 91 on the live B75 definition. Its exact baseline guard currently fails. Verify authorized and denied roles, replay and concurrency before numbering and testing any installation. Follow with the owner posting guard, transfer reversal and idempotency, then drawer attribution.
5. Address remaining stock conflict, return recovery, storage and lookup contracts. Record SQL and PostgREST results separately. Keep year close, market cost, storage deletion and v2 boundaries as instructed.
