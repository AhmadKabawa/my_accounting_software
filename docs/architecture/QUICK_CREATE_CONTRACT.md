# Quick Create Contract

## Scope

The current quick-create integration is intentionally enabled for the product brand field only. Adding other lookup types requires a separate feature-level decision and implementation.

## Core contract

- `QuickCreateDraft` carries the user-entered name and optional code.
- `QuickCreateContract.create` returns `Either<Failure, QuickCreateResult>`.
- `QuickCreateResult` carries the persisted entity ID, display name and optional code.
- `QuickCreateResolver.resolve` returns a `Failure` when a contract is missing; it does not throw at field interaction time.
- Feature contracts are registered during DI initialization. The product basic-field factory resolves the brand contract and injects it into the brand lookup Cubit.

## Dialog contract

`AppQuickCreateDialog.show` accepts entity-specific title/name/code labels and a save callback returning `Either<Failure, QuickCreateResult>`. It returns the created `QuickCreateResult` directly, or null when cancelled.

While saving, the dialog disables Cancel, disables barrier dismissal and prevents route popping. Failure values remain visible in the dialog. The name limit is defined once by `QuickCreateDialogLimits.nameLength`; Enter submits the form.

## Brand adapter rules

- Empty names return a validation failure.
- A user-supplied code must pass `Slug.isValid`; the code is optional.
- If the generated slug is empty or invalid (for example, an Arabic-only name), the adapter generates a valid `brand-` slug with a random suffix.
- Duplicate lookup is a single server-side name query, not a page-by-page scan.
- An active exact normalized match is returned as the existing brand.
- An inactive exact normalized match returns a specific failure; it is never selected automatically.
- A database duplicate failure (`BrandDuplicateFailure`) is translated to a clear brand-specific message.

## Selection consistency

After successful creation, `BasicBrandField` calls `BasicLookupCubit.insertCreated` and returns the new picker option. The Cubit inserts by ID without duplication. For non-paginated lookups it also updates the local cache; a separate loaded flag prevents a pre-load insertion from suppressing the initial fetch. No reload is performed as part of quick-create.

Name normalization is shared through `CatalogNameNormalizer`, used by both the adapter and `AppEntityPicker`.

## Verification expectations

Cover Arabic-only and mixed-language names, invalid optional codes, empty names, active/inactive duplicates, one server query, IDs outside the first 100 paged results, non-paginated cache insertion, rebuilds during save, dialog dismissal protection, failure display, and a 360px viewport.
