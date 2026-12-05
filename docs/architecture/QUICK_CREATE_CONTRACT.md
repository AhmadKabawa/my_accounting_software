# Quick Create Contract

## Scope and pattern authority

`docs/implementation/QUICK_CREATE_STEP_0_STUDY.md` is the architecture authority. It defines a mixed model: Direct quick-create for simple references, specialized editors for structured entities, derived values for computed fields, and Owner Route for centrally owned workflows. This implementation does not expand the picker UI or duplicate owner CRUD.

## Core contract

- `QuickCreateDraft` carries a name, optional code, and optional shallowly immutable `extras` map.
- `QuickCreateResult` carries persisted ID, display name, optional code, and optional shallowly immutable `extras` map.
- Both maps are copied on construction, exposed through an unmodifiable view, and included in Equatable `props`.
- `QuickCreateSpec` centralizes the key, title/name/code localization keys, and extra-field metadata.
- `QuickCreateResolver.resolve` returns a Failure when a contract is missing.
- `QuickCreateKeys` contains only enabled direct adapters: brand and productType. Owner Route / specialized / derived entities have no key and no adapter.

## Dialog limitation

`AppQuickCreateDialog` currently collects **name and code only**. The `extras` contract is ready for future use, but the dialog has no extra-field controls and does not collect or persist extras. No picker or product UI was changed in this task.

## Product type adapter

- Trims and collapses whitespace; rejects an empty name.
- Validates a supplied code against `Slug.isValid` and the 50-character domain limit.
- Makes one bounded server-filtered `getPage` query by name (page 1, 100 rows); it does not scan pages.
- Uses `CatalogNameNormalizer` for Arabic normalized duplicate matching.
- Returns an active normalized duplicate instead of creating another row; rejects an inactive duplicate with a dedicated localized failure.
- Creates through the owning `ProductTypesRepository`; create failures pass through unchanged.
- If code is omitted, derives an ASCII slug or generates a valid unique-shaped `product-type-` fallback.

The bounded query follows the existing Brand adapter's one-request pattern. It is not a guarantee of duplicate detection beyond the server query's returned 100 rows; the database unique constraint remains the final concurrency guard.

## Authorization evidence

The repository contains a database-extracted policy snapshot in `docs/backend/DATA_MODEL.md` (header identifies the test project and extraction date 2026-12-02):
- `brands`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, brands).
- `product_types`: RLS is on; read is open; write is `perm[masterdata.manage]` (§8, product_types).
- §12 describes the standard policy set as separate `p_insert`, `p_update`, and `p_delete` policies, with the permission predicate enforced by database policy expressions. This is server-side RLS evidence, not a UI-only check.

No repository migration file specifically creating these two table policies was found in the tracked SQL files; the evidence here is the extracted `DATA_MODEL.md` snapshot, not a migration source. The pending CAT-02 SQL artifacts are product-save function drafts and do not define these lookup-table policies.

**Permission mismatch to resolve:** `QUICK_CREATE_STEP_0_STUDY.md` describes the UI capability as `catalog.manage`, while the extracted table write policies require `masterdata.manage` for both brands and product_types. A user with only `catalog.manage` may see the quick-add affordance yet be rejected by RLS. This task does not weaken or alter the server policy; align the capability/role assignment or approve a policy change separately. Confirm the live policies and authenticated/anon INSERT behavior in Supabase before release.

## Verification

The branch push workflow owns the formatter auto-fix pass across `lib/` and `test/`; the pull-request workflow verifies formatting without modifying files.

Run formatting, analysis, adapter tests, and the repository CI workflow. No local Flutter SDK is available in the ChatGPT execution environment; results must be read from GitHub Actions and must not be represented as locally run.
