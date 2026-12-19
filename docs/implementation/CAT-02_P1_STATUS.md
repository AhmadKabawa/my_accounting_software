# CAT-02 P1 — implementation status

**Work branch:** `merge/cat02-ui-1-foundation`  
**Base:** `vscode`  
**Pull request:** #62 — https://github.com/AhmadKabawa/my_accounting_software/pull/62  
**Status:** merged via PR #62 into `vscode`. Merge commit: `d7679cc54b8eb6ae7d89fc14acf2d538e02da90a`.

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

1. Earlier CI on the previous head reported formatting and Analyze passing, with 1,991 tests passed and 2 failed. The failures exposed a namespace-regex issue (valid `cat02.*` keys) and an extension-regex issue in the product-image path validator; both intended regex fixes are present on this branch.
2. The subsequent CI run (#4186) failed in `Analyze` before tests could start. The log identified a malformed edit in `test/localization/key_registry_test.dart`: the key-format test had been truncated and a duplicate tail was left after the closing brace. This was corrected by restoring the complete test and using single regex escapes in Dart raw strings.
3. The previously documented candidate SHA `e91f6ad409bafc3f864898ba4a83018c1486a64` could not be resolved by GitHub (no commit found). The confirmed merge SHA is `d7679cc54b8eb6ae7d89fc14acf2d538e02da90a`. The Actions integration did not return a run for the merge SHA itself. However, the current `vscode` head used as the base for follow-up PR #64 is `443a5715c8922553884b5b47820ec7f162c6a23d`; its latest completed Flutter CI run is [#4197](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46998965429), conclusion `success`, with Setup Flutter, dependencies, formatting, Analyze, and all tests successful. Run #4198 was cancelled on the same SHA and is not a failure. Per the follow-up task instruction, the prior test repairs are treated as restored; this statement is supported by run #4197 on the latest `vscode` base head, not by a run on the older merge SHA. Flutter/Dart were not run locally; this environment has no Flutter SDK.
4. Storage cleanup adapter is implemented and unit-tested at the request-construction boundary; live Storage HTTP/RLS behavior remains unverified.
5. All UI is placeholder-only by design. P2–P16 still implement their owned behavior.
6. No REST/JWT, Storage HTTP, RLS, or live RPC acceptance test was run or claimed.
7. PR #62's successful CI evidence from its earlier candidate head is [Flutter CI run #4193](https://github.com/AhmadKabawa/my_accounting_software/actions/runs/46992654267) on `3bad04230851291e4f80374cb706f6b4b60e3b72` (conclusion: success); push run #4192 on the same SHA also succeeded. These runs predate the final format-only child commit and the PR merge; they are not the merge SHA and are not represented as a latest-`vscode` run. The Actions integration returned no workflow run for the merge SHA.

## Handoff rule

P2 must not start until this P1 branch is reviewed and merged into `vscode`. P3 depends on the shared contracts and the block registry. The exact owner/key/payload/stage handoff is in `CAT-02_UI_CONTRACTS.md`.
