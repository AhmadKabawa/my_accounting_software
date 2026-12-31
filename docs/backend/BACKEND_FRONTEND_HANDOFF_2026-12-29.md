# Backend contracts to integrate in Flutter

Reviewed Flutter at main commit `8f477aa2` and backend contracts 93 and 94 on this branch. This is a source review. Runtime acceptance of the revised Flutter flows is pending.

| Priority | Screen | Required change | Acceptance tests |
| --- | --- | --- | --- |
| 1 | Purchasing returns | Save the draft, then read the server quote via `purchase_return_quote`. Use its total and currency for refund. Remove the blanket discount block in `return_editor_cubit.dart` once this flow is wired. | Discounted invoice with tax and partial quantity, four-decimal refund match, stale quote and scope denial. |
| 1 | Purchasing returns and supplier refund | Use `get_or_create_purchase_return_refund_draft` before opening cash refund. Resume the same payment after interruption. Use the scoped `purchase_return_stock_available` to determine whether the saved draft can post. Keep stock quantities as an optional display for actors with inventory access. | Retry before allocations, ERP18 conflict, ERP04 insufficient stock, ERP16 for insufficient permission. |
| 2 | Product type editor | The current localized ERP28 entry describes missing required attributes only. Map `details=PRODUCT_TYPE_LOCKED` separately and keep `REQUIRED_ATTRIBUTES_MISSING` as a validation error. | Locked draft and published product, missing new-type properties, editable empty draft. |
| Pending B-74 | Opening readiness and system settings | Keep the current UI gate until the server contract defines branch readiness and a stable `OPENING_NOT_READY` response. Verify enabled and disabled saves with the correct role. | Global and branch scopes, readiness change between screen read and save, and rejection without settings permission. |

See [PUR-04](applied_migrations/2026-12-29/94_PUR04_CONTRACT.md) and [B-61](applied_migrations/2026-12-29/93_B61_CONTRACT.md) for field-level contracts and test evidence. Flutter changes belong in a separate integration change.

## Closeout evidence

- Category-depth 112, color identity/hue 113 and admin access save 115 are registered in the approved test database. See [literal exports and test versions](applied_migrations/2026-12-29/LEDGER_EXPORT.md). This establishes database inventory. Client capability activation needs its own permission and route tests.
- Stock adjustments still need the error-contract transition for stale revisions and `STOCK_CHANGED`. Validate the exact code/details and refresh behavior together when an approved backend migration is ready. The earlier statement about an implicit SQLSTATE is superseded on the test project by registered 120 and the signed ERP22 checks in the closeout supplement.
- N-05 draft recovery across editor sessions still needs the [server-owned recovery contract](applied_migrations/2026-12-29/N05_RETURN_RECOVERY_BOUNDARY.md). The existing request ID is usable while the editor keeps the same request. Retain the ID and pending payload across reopening before attempting replay. The current branch document list is not a creator-only recovery endpoint.
- For T-B3, the current transfer picker maps missing account balances to unavailable. Recheck finance-manage-only, finance viewer, wrong branch and currencies using the [staged balance contract](https://github.com/AhmadKabawa/my_accounting_software/tree/cd605d8bb860c3d536c935ad86b4c919f508c0fe). Migration 121 is registered on test and signed scoped reads confirmed omission of an inaccessible balance. See the closeout supplement.
- Track [database verification and blockers](applied_migrations/2026-12-29/CLOSEOUT_VERIFICATION.md) separately from Flutter CI. This branch contains no Flutter changes.


## Consolidated closeout supplement

- [Finance and purchasing source review](applied_migrations/2026-12-30/finance/FINANCE_FLUTTER_HANDOFF.md) covers 118–126, retry identities, revision, receipt scope, errors, owner movement history and existing callers.
- [Catalog and POS source review](applied_migrations/2026-12-30/catalog/FLUTTER_CATALOG.md) covers 127–131, B-39 and B-47, pagination, decimal transport, image attachment, errors and stale responses.
- [Signed HTTP evidence](applied_migrations/2026-12-30/HTTP.md) and [literal registered SQL](applied_migrations/2026-12-30/README.md) supersede earlier deployment-status snapshots for the approved test project only. 124 is registered and creator recovery passed in signed HTTP. Editor persistence, activation and the other Flutter scenarios remain separate. No lib changes were authorized or made.
- [Unnumbered proposals](pending_migrations/closeout_acceptance/FINANCE_CANDIDATES.md) remain unavailable in deployed RPCs. Do not wire unsupported endpoints until authorized deployment and runtime acceptance.
