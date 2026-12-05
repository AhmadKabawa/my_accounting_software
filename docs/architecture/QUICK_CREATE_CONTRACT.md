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

No Supabase migration directory or migration defining product_types/brands RLS policies was found in the repository tree reviewed for this change. The pending CAT-02 SQL artifacts are product-save function drafts, not table-policy migrations, and do not prove direct INSERT authorization for either lookup table. Therefore write protection for `product_types` and `brands` is **لم يتأكد من المستودع**. Verify the live `pg_policies`, grants, and authenticated/anon INSERT behavior in Supabase before relying on server-side protection.

## Verification

Run formatting, analysis, adapter tests, and the repository CI workflow. No local Flutter SDK is available in the ChatGPT execution environment; results must be read from GitHub Actions and must not be represented as locally run.
