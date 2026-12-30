# Backend closeout execution plan and remaining work — 2026-12-30

Scope: approved Supabase test project `mgtkjmkaydqrugvhplci` only. This snapshot follows the [integration execution plan](https://github.com/AhmadKabawa/my_accounting_software/blob/integration/backend-closeout/docs/backend/BACKEND_CLOSEOUT_EXECUTION_PLAN.md) and verified GitHub PRs. The owner's request authorizes promotion of completed evidence to main; it does not authorize applying unaccepted migrations or changing production or Flutter implementation.

## Completed and promoted evidence

| Scope | Integration / source | Main promotion |
|---|---|---|
| Baseline archive, 14 test-applied migration definitions, 16 cost-view SQL assertions | [#385](https://github.com/AhmadKabawa/my_accounting_software/pull/385), [#386](https://github.com/AhmadKabawa/my_accounting_software/pull/386) | [#388](https://github.com/AhmadKabawa/my_accounting_software/pull/388) |
| 181 authenticated SECURITY DEFINER signatures, transfer reversal/replay, image-path/attachment denial | [#387](https://github.com/AhmadKabawa/my_accounting_software/pull/387), [#395](https://github.com/AhmadKabawa/my_accounting_software/pull/395), [#397](https://github.com/AhmadKabawa/my_accounting_software/pull/397) | [#400](https://github.com/AhmadKabawa/my_accounting_software/pull/400) |
| Barcode, catalog lifecycle, owner search, return branch read, transfer UUID, authorization probes, journal/fiscal locks and nine B-71 posting paths | [#398](https://github.com/AhmadKabawa/my_accounting_software/pull/398), [#403](https://github.com/AhmadKabawa/my_accounting_software/pull/403), [#404](https://github.com/AhmadKabawa/my_accounting_software/pull/404), [#407](https://github.com/AhmadKabawa/my_accounting_software/pull/407), [#408](https://github.com/AhmadKabawa/my_accounting_software/pull/408) | [#410](https://github.com/AhmadKabawa/my_accounting_software/pull/410), main `9da31888` |
| CAT-10 inheritance/mixed units, inactive customer denial, cash refund/replay | [#415](https://github.com/AhmadKabawa/my_accounting_software/pull/415) | [#417](https://github.com/AhmadKabawa/my_accounting_software/pull/417), main `dd40d0f3`; full CI 52814707937 |
| B-47 color-batch atomicity, typed published attributes, mandatory attributes/care | [#419](https://github.com/AhmadKabawa/my_accounting_software/pull/419), source `89e66b29` | Evidence files included in this handoff; source CI 52814749121 |
| O-B7 owner history, T-B2 financial draft cancellation boundary | [source evidence](https://github.com/AhmadKabawa/my_accounting_software/tree/69565fcb5976411d3076907e2c4781b42b9e8ca9) | Evidence files included in this handoff |

The archive reflects test-ledger definitions, not a production deployment. These reports record the successful rollback-only SQL probes and actual anonymous PostgREST denials separately. Simulated JWT claims inside SQL are not real signed HTTP requests. B-71 has nine of nine posting paths covered at the SQL level, not full runtime acceptance. Migration number 114 was not found in the inspected ledger/branches; reason unverified. The deployed Edge source resolves the password-reset caller; the leaked-password setting still needs provider-side verification.

## Candidate migrations: preserved, NOT applied or promoted

As recorded by the last test-ledger verification, all 14 candidates 118–131 remain unregistered. Keep their source branches and draft PRs; passing Flutter CI and rollback SQL does not authorize installation. The draft PRs' CI success is on the listed heads, not a guarantee of compatibility with future main.

| Candidate | Source and preserved scope | Missing acceptance |
|---|---|---|
| 118 owner party role | [#393](https://github.com/AhmadKabawa/my_accounting_software/pull/393) | signed allowed/denied; concurrent committed owner saves |
| 119 owner payment guard | [#394](https://github.com/AhmadKabawa/my_accounting_software/pull/394) | signed roles, committed owner disable/post race, reason contract |
| 120 inventory conflict ERP22 | [#396](https://github.com/AhmadKabawa/my_accounting_software/pull/396) | signed roles and post against committed stock change |
| 121 transfer balance scope | [#406](https://github.com/AhmadKabawa/my_accounting_software/pull/406) | signed scope, affected balance screens |
| 122 active-owner share | [branch commit](https://github.com/AhmadKabawa/my_accounting_software/tree/74c79cf311f179aaad27fa792e40d132d05664a3) | signed roles and snapshot concurrency; prepare PR |
| 123 cash drawer attribution | [#409](https://github.com/AhmadKabawa/my_accounting_software/pull/409) | signed actors, competing shift close, Flutter error mapping |
| 124 return draft recovery | [#411](https://github.com/AhmadKabawa/my_accounting_software/pull/411), [aborted-save evidence](https://github.com/AhmadKabawa/my_accounting_software/tree/9b284e03a50ec460c5747e7a660ef2d314633050) | signed requests, reopened editor, committed lost reply and two independent writers |
| 125 money transfer receipt | [#412](https://github.com/AhmadKabawa/my_accounting_software/pull/412), [aborted-save evidence](https://github.com/AhmadKabawa/my_accounting_software/tree/1ad50b3b6b1eaea3d7e960cbe11190c685c42b9e) | signed requests, committed lost reply/race, Flutter reconciliation |
| 126 atomic owner voucher receipt | [#413](https://github.com/AhmadKabawa/my_accounting_software/pull/413) | signed actors and committed race |
| 127 inventory picker search | [#414](https://github.com/AhmadKabawa/my_accounting_software/pull/414) | signed roles, actual performance and Flutter picker |
| 128 party-code suggestion | [#416](https://github.com/AhmadKabawa/my_accounting_software/pull/416) | signed concurrent clients and Flutter save behavior |
| 129 CAT-10 server-rounded preview | [#416](https://github.com/AhmadKabawa/my_accounting_software/pull/416) | signed requests, actual screen and price/history acceptance |
| 130 CAT-10 scoped audit history | [#416](https://github.com/AhmadKabawa/my_accounting_software/pull/416) | signed scopes, Flutter pagination/labels |
| 131 POS favorites before pagination | [branch commit](https://github.com/AhmadKabawa/my_accounting_software/tree/8033580fd6045a0bca590ba02caa3259ee63e6cc) | signed own-shift scope, actual POS/latency; prepare PR |

## Next steps in dependency order

1. Reconcile latest main with the integration branch without overwriting owner changes. Verify migration ledger before any action; inspect candidate baseline/rollback, exact current definitions, grants and dependency ordering. Do not reapply installed migrations.
2. Obtain an authorized isolated visible test deployment path and signed test actors (allowed, denied, branch/warehouse-limited, anonymous). Use secure credentials outside Git. Candidate SQL in an aborted transaction cannot be tested as a committed HTTP endpoint. Prove real REST/JWT, independent committed races, replay and failure atomicity against synthetic fixtures; record actual outcomes separately from Flutter CI. Apply a candidate only after all required gates and approval.
3. Financial: finish explicit financial draft cancellation RPC/contract (operating permission on both accounts, state/version/replay, no posted effects, concurrent cancel/post); warehouse `cancel_transfer` is not that contract. Owner history SQL order/scope/readback passed, but signed PostgREST embedding and Flutter pagination remain. Verify transfer reversal and owner voucher/drawer committed races and receipt scope.
4. Catalog/purchasing: finish remaining B-47 matrix (including signed REST/Storage), B-39 authorized upload/attachment and separately gated deletion, CAT-10 synchronization/rounding/history, return recovery and inventory/POS selector acceptance. Concurrent party-code allocation and Flutter retry behavior must be explicit, not inferred from SQL. Distinguish return replay (original draft) from transfer changed-payload conflict and unavailable receipt.
5. Remaining assurance: B-70 atomic and idempotent saves; B-71 signed HTTP acceptance of all nine paths; Stage 4 REST/JWT matrix and SECURITY DEFINER authorization, leaked-password protection. The 19 internal RLS-without-policy notices had zero client grants in the inspected snapshot; no blanket REVOKE.
6. Frontend handoff: keep application code unchanged in backend task. Use [BACKEND_FRONTEND_HANDOFF_2026-12-29.md](BACKEND_FRONTEND_HANDOFF_2026-12-29.md) plus each candidate's documented contract; verify actual screen behavior only when owner authorizes that frontend work.
7. Keep original exclusions: no live/production changes without separate approval; no DROP/data deletion/mass REVOKE, orphan storage deletion or secrets. Year close (62), market cost (13/14/B-64), product deletion are proposals/tests only; no TIMEZONE or B-73 tax changes; B-06/B-13/B-40/B-41 and v2 remain outside scope. Keep BACKEND_REQUESTS.md at its existing 796-line baseline.

## Completion gates

- Every independent evidence promotion: inspect the exact diff, preserve latest main, run full Flutter CI (Analyze including Chrome, eight shards, gate) and verify tested tree before merge.
- Every candidate: exact guard, rollback, dry-run, allowed/denied/retry/concurrency SQL, real signed HTTP and independent committed business acceptance on the approved test project. Separate Flutter acceptance as required.
- Do not mark the backend task complete until the remaining contracts and runtime acceptance are either verified or explicitly deferred by the owner. Nothing in this handoff applies a database migration.
