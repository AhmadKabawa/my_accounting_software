# CAT-02 P4 implementation progress

Branch under review: `feat/cat02-p4-wizard-basic`
Formatting/verification branch: `merge/cat02-p4-format`
Base: `vscode` at `0f07954e4105c04b0ae02cb91a1cb0e7dcf2107a`
Draft PR: #73

## Implemented

- W1/W2 product wizard, using the P2 picker barrel and P2 `LookupPickerCubit`, `LookupSinglePicker`, `CategorySelectionPicker`, `LookupMultiPicker`, and `QuickAddCoordinator`.
- Server permission is checked through `ProductDetailsScope.fromAccess(productId: null)`; the create wizard does not show when `catalog.manage` is unavailable.
- W1 captures name, product type, brand, origin country, model code, description and authenticity status. W2 supports optional categories with exactly one primary selection when any category is selected, and optional multiple genders.
- Slugs are generated with brand slug (or `p`), ASCII-only model-code material and a six-character base36 suffix. Only SQLSTATE `23505` is retried, at most three times.
- Draft creation uses the documented `create_product_draft` RPC argument names and server-owned fields are excluded from the header allowlist. `p_copy_size_groups=true` and `p_copy_sizes=false`.
- The wizard page, W1 step, W2 step, form and unsaved-change guard are split into files under 250 lines. The width uses `ScreenEngine.maxContentWidth`; no `DropdownButtonFormField` or guessed `/catalog` route remains.
- Quick-add controls are omitted when `QuickCreateLauncher` is not registered. The CAT-07 handoff is recorded in `docs/OPEN_DECISIONS.md`.
- `ProductDetailsScope` has only the approved optional `previewHub` and `events` fields. The runtime passes its owned instances through `fromAccess`; the 01.1/01.2/01.6 builders pass scope. `ProductBlockSpec` and block registration are unchanged.
- `BasicSections.ensure(scope)` registers one page-scoped `ProductHeaderSection` and one `ProductCategoriesSection`; both share one memoized initial GET. Header fields and embedded type/brand/country names, category rows, gender rows and type-lock counts are mapped by the basic data model.
- 01.1 and 01.6 share the same header Cubit. 01.1 edits the six identity fields; 01.6 edits slug and authenticity. Header payload is the full desired header state and excludes `status`, `variant_key`, and `updated_at`.
- 01.2 emits both top-level B-57 keys `categories` and `genders`; every category row includes `is_primary`. The section preserves submitted baselines and in-flight edits for discard/save behavior.
- Product type is locked when variants, product attribute values or product option values exist. A change while unlocked requires confirmation explaining the attribute/size-group effect. Lock counts refresh after `SaveCompleted`.
- One P4 aggregator publishes `IdentityPreviewSlice` with the exact nine keys and `StepStatusSlice` for R10 steps 1 and 2. Publication is null-safe through `scope.previewHub?.publish(...)`. The exact contract is appended to `CAT-02_UI_CONTRACTS.md`.
- The picker boundary exception is restricted to `details/pickers/presentation/pickers.dart` and `details/pickers/di/pickers_di.dart` for wizard-owned files. Negative tests still reject other picker files. Basic-owned blocks use Core `SearchableDropdown`/`AppChipSelect` and the existing catalog lookup use cases; they do not import the sibling picker owner.
- Added tests for one shared GET, embedded response mapping, section payloads, saved baselines, in-flight edits, type lock and `SaveCompleted` refresh, exact preview keys/step numbers, runtime object identity/close, picker boundaries, and W1/W2 plus 01.1/01.2/01.6 responsive matrices (360/600/900/1200, RTL/LTR, light/dark).

## Upstream contract reused

P2 is already present on `vscode` (merged PR #65). `SearchCatalogLookupUseCase` and the P2 wizard picker APIs exist. The database draft RPC contract is documented in `docs/backend/DATA_MODEL.md`.

## Not verified / remaining decision

- No live Supabase REST/JWT request was performed. The embedded GET shape and mapper are covered by fake repository/model tests only; verify the relation embedding and RLS against the live project before treating that behavior as production-verified.
- Category ancestor paths are best-effort from the currently loaded lookup rows; the UI does not recursively fetch every missing ancestor.
- A UNIQUE slug collision (SQLSTATE `23505`) during an edit save currently reaches the P3B coordinator error surface. Mapping it directly to the slug field requires a shared section/coordinator error-contract extension and is recorded in `docs/OPEN_DECISIONS.md`; P4 does not alter that contract.
- Whether the CAT-07 quick-create route should be pushed when no launcher exists remains an explicit open decision; P4 hides the add control instead of guessing a route.
- No local Flutter/Dart commands were run. GitHub Actions is the verification source of truth.
- PR #73 remains draft. Do not merge to `vscode` until the final formatted head has green CI and the remaining open decisions are understood.

## Scope guard

No direct changes were made to `vscode`. No P5 color files, `ProductBlockSpec`, block registration, or `key_registry.dart` were changed. The only shared contract change is the two explicitly approved optional scope fields and the runtime pass-through.


## Formatting verification

The PR formatting check is non-blocking. Run 47212798110 reported 33 files that `dart format` would change; the check did not modify the branch. No local Flutter or Dart formatter was run, so final formatting remains NOT_VERIFIED. The push-only formatter workflow did not produce a run for the connector-created branch commits.
