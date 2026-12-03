# CAT-02 P4 implementation progress

Branch: `feat/cat02-p4-wizard-basic`
Base: `vscode` at `0f07954e4105c04b0ae02cb91a1cb0e7dcf2107a`
Draft PR: #73

## Implemented on this branch

- W1/W2 two-step product wizard page, with server-backed lookup pickers for product types, brands, countries, categories and genders.
- Uses the existing P2 `LookupPickerCubit`, `LookupSinglePicker`, `LookupMultiPicker`, `CategorySelectionPicker`, and `QuickAddCoordinator`; no duplicate picker implementation was introduced.
- Server permission is checked through `ProductDetailsScope.fromAccess(productId: null)`; the wizard does not initialize create dependencies or show create controls without `catalog.manage`.
- W1 form supports name (250), model code (100), product type, brand, country of origin, authenticity status and description.
- W2 preserves the W1 values when navigating back, supports multiple categories with one primary category, and multiple genders.
- The atomic `create_product_draft` RPC is called through `IApiClient` using the documented W2 argument names. No backend-managed `status` is sent; `p_copy_size_groups=true` and `p_copy_sizes=false`.
- Slug generation uses a brand slug (or `p`), ASCII-only model-code slug material (no transliteration), and a six-character base36 suffix. Only SQLSTATE `23505` is retried, with a maximum of three attempts.
- Added tests for slug rules, draft command validation, W1/W2 state retention, slug retry, and permission-denied rendering.

## Verified upstream dependencies

P2 is already present on `vscode` (merged PR #65). In particular, `SearchCatalogLookupUseCase`, the picker widgets/cubit, and `QuickAddCoordinator` exist. P4 reuses them.

The database contract in `docs/backend/DATA_MODEL.md` describes `create_product_draft` as SECURITY INVOKER, authenticated-only, requiring `catalog.manage`, and returning `product_id`, `slug`, `updated_at`, categories, genders, size groups and sizes. The RPC contract also says a slug collision is SQLSTATE `23505` and the client is responsible for retrying with a new suffix.

## Not complete / not verified

- The shared `ProductDetailsScope` now exposes optional `previewHub` and `events`; the runtime passes its owned instances through `fromAccess`, and the 01.1/01.2/01.6 builders pass `scope` without changing `ProductBlockSpec` or the block registry inventory. Runtime identity/close coverage was added. The three blocks remain placeholders; `BasicSections.ensure(scope)`, one-GET header/categories loading, B-57 section payloads and preview publication remain incomplete.
- Product-type locking based on existing variant/attribute-value counts and the pre-change confirmation flow are not implemented yet.
- Category path enrichment is best-effort from currently loaded lookup rows; full parent-chain loading is not complete.
- No live REST/JWT request has been performed against Supabase.
- The wizard page, W1 widget, W2 widget and unsaved-guard unit have been split into files under 250 lines. Raw `DropdownButtonFormField` and the literal max-width were removed; the width now uses `ScreenEngine.maxContentWidth`.
- The boundary test allows only the two explicitly approved picker entry points for wizard imports and includes a negative test for all other picker files.
- Quick-create add buttons are hidden when `QuickCreateLauncher` is not registered; the CAT-07 route handoff is recorded in `docs/OPEN_DECISIONS.md` and no guessed `/catalog` route remains.
- The wizard localization enum's `name` member shadowed the enum-name interpolation, producing duplicate keys. Its key getter now derives the constant suffix from `toString()`; `key_registry.dart` remains untouched and `basic_keys.dart` was restored to `vscode`.
- CI run `47207590107` failed (2,121 passed, 7 failed); the known failure causes were addressed on this branch. New CI run `47210246972` is in progress. No success is claimed until it completes.
- No local Flutter/Dart commands were run. GitHub Actions is the source of truth.
- PR #73 is draft and must not be merged until the remaining P4 work and CI verification are complete.

## Scope guard

No changes were made to `vscode`. No changes were made to P5-owned color files. The shared `ProductDetailsScope` contract and `ProductBlockSpec` type were not changed.
