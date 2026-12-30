# Finance and purchasing proposals, 2026-12-30

Test target `mgtkjmkaydqrugvhplci`, latest ledger version `20261230191015` at dry run. These are three independent, unnumbered proposals. None has a ledger entry. Recheck Sales Portal reservations, the ledger and effective definitions before assigning any number. After each future registration the other guards intentionally require fresh review.

Each dry run used an explicit transaction, the named proposal, its matching `_tests.sql`, its `_rollback.sql`, a result query and an outer rollback. Use a disposable test fixture only. PostgreSQL sequences can advance. SQL claims were simulated using an active test administrator and, where required, an unknown subject. No Auth or role record was changed. The results below cover neither signed HTTP nor a committed race.

## T-B2

`money_transfer_cancel.sql` adds `cancel_money_transfer_draft(p_request_id,p_transfer_id,p_transfer_uuid,p_expected_updated_at)`. Persist the UUID for this cancellation attempt and the exact revision returned by the detail read. Cancellation has its own request key, separate from the 125 creation key. Require `finance.manage`, both branch-bound accounts in operating scope and the original draft identity. Lock the same transfer as posting, then lock both accounts by ID. The restrictive UPDATE policy applies to both old and new rows so a direct status PATCH fails. Valid direct draft edits now also require operating access on both sides. Review all non-RPC writers before deployment.

Read `transfer_id,status,updated_at,replayed`. After a lost reply repeat the same request. Refresh on `ERP22/TRANSFER_CANCEL_STALE`, review the original operation on `TRANSFER_CANCEL_CONFLICT`, and stop on `TRANSFER_CANCEL_UNAVAILABLE` or `TRANSFER_CANCEL_EFFECTS`. For `ERP02`, reload current state and never convert cancellation to reversal automatically. Reversing a posted original is a different action with `accounting.post`.

`TB2_CANCEL_AND_DISABLE_PASS` covered the 125 save/receipt retry and conflict, direct PATCH rejection, wrong identity, missing permission, stale revision, aborted cancellation, successful retry, changed retry and second-key rejection. Posting after cancellation produced ERP02. One cancellation receipt remained inside the test transaction, with zero movements, journals or reversals. The operational rollback removes client EXECUTE only and intentionally keeps the restrictive policy and receipts. Outer rollback left no proposal objects.

## B-70

`b70_purchase_invoice_once.sql` adds an opt-in creation call. Keep `save_purchase_invoice_draft` for deliberate edits. It retains its existing invoker RLS, tax, FX and server arithmetic. Legacy creation is still callable and can duplicate an invoice without a supplier number. Switching the caller is necessary.

1. Before creation, persist a random request UUID and the exact header and ordered item array. Preserve JSON value types, numeric scale and array order. The server stores a digest of PostgreSQL JSONB text and the recorded warehouse IDs, with no request body in the receipt.
2. Call `create_purchase_invoice_draft_once(p_request_id,p_header,p_items)`. The wrapper runs as the invoker. An insert trigger captures the receipt inside the same transaction. The transaction-local envelope provides request metadata only. Authorization and identity come from the caller and inserted row.
3. After interruption call `get_purchase_invoice_draft_receipt(p_request_id)`. Include both optional original payload fields to verify the digest. A null result means no receipt under this actor. Retry only with the same actor, UUID and payload. The reply contains `invoice_id,status,replayed`. Reload current details even on replay.
4. Either purchasing.create or purchasing.post is required. Recovery rechecks original and current operating scope, including warehouses. ERP16 blocks access. ERP22 details `INVOICE_REQUEST_CONFLICT` and `INVOICE_REQUEST_UNAVAILABLE` require reconciliation. Do not generate another key on an uncertain outcome.

`B70_INVOICE_REPLAY_AND_DISABLE_PASS` covered invalid lines, aborted creation, unnumbered exact replay, readback, mismatched items, denied subject, original actor recovery, synthetic unavailable receipt and separate legacy creation. Only one invoice and one line were created for the successful key, with the expected total. Operational rollback disables the new trigger and both client RPCs, retaining receipts. A separate catalog read confirmed the outer rollback removed the three added functions.

## O-B4

`owner_reason_guard.sql` adds one check inside the existing owner branch of the public posting wrapper. It locks and verifies an active PAYMENT reason matching the owner direction with a GL account before entering the posting core. Existing permissions and non-owner flows remain in place. On `ERP17/OWNER_REASON_UNAVAILABLE`, refresh eligible reasons and revalidate the voucher.

`OWNER_REASON_GUARD_AND_RESTORE_PASS` rejected a disabled reason and a mismatched payment type with no movement or journal. Restoring the matching reason allowed exactly one posting, one movement and one journal. Reposting produced ERP02. The rollback restored the exact prior wrapper definition. That prior definition permits the disabled-reason case, so rollback requires operational review.

## Required independent acceptance before promotion

- T-B2. Use fresh transfers in both directions. Hold cancellation in session A and start posting in B. Confirm actual lock wait, then commit A and require ERP02 in B and zero financial effects. Reverse the order on a fresh transfer. Expect two balanced movements, one journal, no cancellation receipt and ERP02 on cancellation. Repeat with A aborting, two identical cancellation requests, operating access on only one side, view-only PATCH and shift closure.
- B-70. Submit identical unnumbered requests with one allowed actor from two clients. Pause A before commit, confirm B waits, then commit A. Require one invoice, one line set and one receipt. Repeat with A aborting, changed payload, response discarded after commit, different actor, warehouse/branch access loss and restoration, and a concurrent manual supplier-number collision.
- O-B4. In one session disable the reason or owner and compete with posting. Test both commit orders and rollback. Require one valid posting or an explicit denial with zero effects. Check non-owner paths, reversal, and reasons currently in use before adopting stricter enforcement.
- Run signed anonymous, denied, scoped and allowed HTTP cases after separately authorized test installation. No candidate can be reached from another connection while its DDL is uncommitted. Keep the tests separate from Flutter CI.
