# 124 Concurrency acceptance

Use only the approved test target with an authorized visible candidate and isolated fixtures. Confirm the version ledger before installation. Capture request timestamps, response status, returned ID, draft/receipt counts, and final line identity. Keep account credentials out of the record.

1. Use two independent authenticated clients for the same actor and synthetic invoice. Send the same UUID and identical payload concurrently. Confirm overlap and one draft, one receipt and the same ID from both responses.
2. End the initial transaction before commit. A new client should find no recovery row, and the same original request should create exactly one draft when retried.
3. Commit the initial save and discard its reply. The second client should recover it by UUID before any retry. A changed replay payload should leave the original draft content unchanged. A deliberate edit must use the existing revision contract.
4. A coworker should retain normal branch reading and get no creator recovery. Deny out-of-branch, inactive warehouse, and lost permissions.
5. Keep request identity fixed and repeat the scenario with signed tokens through PostgREST and with a reopened Flutter editor. Signed and committed cases are pending.
