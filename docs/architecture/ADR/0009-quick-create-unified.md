# ADR: Unified quick-create through full entity editors

- **Status:** Accepted
- **Date:** 2026-12-06
- **Scope:** Catalog entity pickers in product details and the shared Core picker.

## Context

The picker previously had more than one creation path: some fields opened the full feature editor through the application launcher, while the wizard could fall back to a generic short form backed by `QuickCreateContract`. That split duplicated form behavior and made the created-record ID dependent on comparing lookup lists before and after the dialog.

Server-backed lookups such as brands and categories are paginated for search. A newly created row can sort outside page one, so a page snapshot cannot reliably identify it. Concurrent creates also make list-diff identification ambiguous.

## Decision

Every picker-originated quick create follows one route:

`AppEntityPicker → AppEntityQuickAdd → QuickCreateLauncher → AppQuickCreateLauncher → showXEditor → CrudEditorDialog → showAppFormDialog`

1. The full feature editor is the only source of truth for fields, validation, permissions, localization, dirty state, persistence, and success/failure behavior.
2. There is no separate “quick mode” or generic short form for picker creation.
3. `AppEntityPicker` owns only the interaction. It does not import features, access the service locator, or persist records.
4. The application adapter maps every `QuickCreateKind` to the owning feature's `showXEditor`.
5. A successful editor returns the persisted integer ID. Cancellation returns `null`.
6. `CrudEditorSuccess` carries the optional result. Existing editor callers that omit it retain the historical boolean success result.
7. `QuickAddCoordinator.quickCreateKindFor` is the exhaustive mapping from `CatalogLookupKind` to `QuickCreateKind`.
8. The picker toolbar exposes one plus action only when `canQuickAdd` is true. The owning feature must set this flag only when the current user has manage permission and the field is editable.
9. After the editor returns an ID, the owning lookup cubit resolves that ID with `loadById`. The repository performs a direct PostgREST query filtered by `id=eq.<id>`, active state, and `limit=1`; it does not fetch or compare lookup lists. The cubit merges the resolved record into current options, selected IDs, and the non-paged local cache. A missing record or lookup failure fails closed; no list-diff fallback is allowed.

## ID resolution and pagination

`SearchCatalogLookupUseCase` returns pages for server-paged kinds (brands and categories). The general `GetCatalogLookupUseCase` endpoint is not used to identify a newly created row because a nominally unpaged PostgREST response can still be subject to the server row cap. Instead, `GetCatalogLookupUseCase.byId(kind, id)` delegates to `CatalogLookupRepository.getLookupById`, which filters by the exact ID and `is_active=eq.true` and requests at most one row. The picker hydrates the record independently of the current search page, then pins it in loaded options, selected IDs, and the non-paged cache.

The hydration is fail-closed: if the lookup request fails or the requested ID is absent, the picker does not guess an item and does not change the selection. No Core contract or write API change is required to return the ID: the ID already exists in the saved entity/effect (or the save result), and the shared CRUD editor now forwards it. The only data-layer addition is a read-by-ID repository method using the existing PostgREST resource; no database migration or write endpoint change is required.

## Alternatives rejected

- **Generic quick form alongside the full editor:** rejected because it duplicates validation, fields, permission checks, translations, and business rules.
- **Before/after lookup list comparison:** rejected because pagination and concurrent creation make the result ambiguous.
- **Guessing by name/code:** rejected because names and codes are not a safe identity under concurrent creation or duplicate constraints.
- **A feature import from Core:** rejected because it violates Core/Features separation.
- **Returning success as a boolean and then comparing lists:** rejected because it discards the persisted identity already available at save time.

## Overlay behavior

- On phones, `showAppFormDialog` presents the full editor as a modal bottom sheet above the picker. The picker suppresses global outside-pointer handling while its quick-add callback is active. Back first dismisses the editor route; the picker remains open.
- On tablet/desktop, the picker remains an `OverlayPortal` panel. Its original above/below placement is retained while scrolling so it follows the field without flipping across it. It still closes when the field leaves its ancestor viewport.
- The picker is not replaced with a different overlay implementation as part of this decision.

## Rules for adding a new quick-create kind

1. Add the enum value to `QuickCreateKind`.
2. Add the matching exhaustive mapping in `QuickAddCoordinator.quickCreateKindFor`.
3. Register the feature's form Cubit/use cases in the catalog DI composition root.
4. Ensure the feature save effect carries the persisted ID; if it does not, extend the effect from the actual create/update result.
5. Make the feature editor return `Future<int?>` and map its saved effect to `CrudEditorSuccess(id)`.
6. Add the feature editor to `AppQuickCreateLauncher._defaultHandlers`.
7. Expose an `AppEntityQuickAdd` from the owning feature using `ProductDetailsQuickAdd`/the shared coordinator; pass `canManage` and busy/read-only state.
8. Add tests for handler coverage, ID return, selection, cancellation, and lookup hydration when the new item is outside the first page.
9. Add or update the Arabic and English action label through the localization registry.
10. Update the picker README and keep the feature editor as the only form implementation.

A mapping-coverage test must fail when an enum value has no default editor handler or no lookup-to-quick-create mapping.

## Initial name and server query

- `initialName` is optional at the `QuickCreateLauncher` and application-adapter boundaries. Feature editors that support an initial name populate their existing name field; editors that do not support it omit the searched name from the quick-add action label.
- The catalog search query supports optional server sorting, code presence, and category level filters. `LookupQuery.sort` carries field and direction, `hasCode` is nullable, and `level` is nullable in behavior.
- Server-paged kinds send search, filter, and sort parameters from `LookupPickerField` through `LookupPickerCubit.applyQuery`. Load-more and retry reuse the same state.
