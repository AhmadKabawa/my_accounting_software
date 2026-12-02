# CAT-02 P1 — implementation status

**Work branch:** `merge/cat02-ui-1-foundation`  
**Base:** `vscode`  
**Pull request:** #62 — https://github.com/AhmadKabawa/my_accounting_software/pull/62  
**Status:** implementation draft; P1 is not closed until full Flutter CI is green and the open verification items below are resolved.

## Implemented

- Shared section contract: `ProductSection`, `ProductSectionKey`, `SectionIssue`.
- Dirty section registry with duplicate-owner protection, dirty-only payload collection, validation collection, explicit discard, and applied-section result distribution.
- Coordinator Cubit calling the existing `SaveProductDefinitionUseCase` with `ProductDefinitionSaveCommand`; it does not duplicate the B-57 command/result/repository.
- Expected timestamp is passed through unchanged as a `DateTime`; the existing data source remains responsible for UTC ISO-8601 serialization.
- ERP30 maps to `SaveStatus.conflict` while retaining dirty section instances. Other failures map to error.
- Save completion event and deferred storage cleanup after successful RPC; cleanup failure is surfaced as a separate event and does not roll back an already-successful save.
- Authenticated `ProductStorageCleanupImpl` uses the existing `IApiClient.delete` against the `product-images` bucket, validates only B-57 `products/<id>/<uuid>.<ext>` and `colors/<id>/<uuid>.<ext>` paths, and de-duplicates cleanup requests.
- Typed product events, preview hub slices, lazy scope, URL location parsing, five visual stages, three stage-one groups, block specs and duplicate-safe block registry.
- All 13 named blocks have honest placeholders and are registered once; ProductPreviewColumn is also present.
- Owner localization enums are registered in the existing key registry. Owner DI entry points are called once from products DI.
- Product create/details routes are session protected; the CAT-02 detail guard permits any authenticated user with a readable access snapshot and does not invent `catalog.view`. Write capability is derived from `catalog.manage`.
- CAT-01 list add and row tap push the new/detail routes; the list remains underneath to retain its query state.
- Folder skeletons are present for the owners. Shared contracts and the block ownership/lifecycle handoff are documented in `CAT-02_UI_CONTRACTS.md`.

## Tests added

- `product_details_contracts_test.dart`: dirty-only and multi-key payload flattening, duplicate B-57 key/section protection, applied-section callback and ID maps, discard, lazy scope, typed preview/event streams, location normalization/round-trip, full unique block inventory, stage groups, ordering and duplicate block IDs.
- `product_draft_coordinator_test.dart`: validation blocking, exact timestamp forwarding, success and cleanup ordering/failure, ERP30 conflict, other failure, missing/no-dirty baseline protection, and edits made while an RPC is in flight.
- `product_details_access_test.dart`: write capability derives from the server `catalog.manage` snapshot; accounts without it remain read-only.
- `product_details_read_route_test.dart`: authenticated read-only access is allowed; a failed access snapshot is denied.
- `product_storage_cleanup_test.dart`: validated authenticated Storage delete path and invalid-path rejection.
- Preview/event buses are tested for typed publication and safe disposal.
- `product_details_routes_test.dart`: create/detail destinations are registered and session-protected; only the list is a static dashboard route.
- `catalog_details_boundaries_test.dart`: sibling owner imports and cross-catalog-feature imports are rejected.

## Not verified / remaining before P1 closure

1. Flutter CI run #4177 on the previous head: formatting and Analyze passed; 1,991 tests passed and 2 failed. Failures: the key-registry namespace validator rejected the valid `cat02.*` section because its regex disallowed digits in the first segment; the product-image path validator accidentally required a literal backslash before the extension. Both causes were corrected on the current branch head (key-registry test now allows lowercase alphanumeric section IDs; Storage path regex now escapes the dot once).
2. Run #4178 was cancelled during a PR state transition; it is not counted as verification.
3. A fresh full CI run on the latest branch head is required to prove both fixes. Flutter/Dart were not run locally; this environment has no Flutter SDK.
4. Storage cleanup adapter is implemented and unit-tested at the request-construction boundary; live Storage HTTP/RLS behavior remains unverified.
5. All UI is placeholder-only by design. P2–P16 still implement their owned behavior.
6. No REST/JWT, Storage HTTP, RLS, or live RPC acceptance test was run or claimed.

## Handoff rule

P2 must not start until this P1 branch is reviewed and merged into `vscode`. P3 depends on the shared contracts and the block registry. The exact owner/key/payload/stage handoff is in `CAT-02_UI_CONTRACTS.md`.
