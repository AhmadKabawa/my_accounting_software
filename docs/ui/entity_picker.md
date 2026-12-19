# Entity picker — mandatory registration and design check

Every new entity or unit must answer: **will other modules select this entity?** Record Yes/No with a reason in the [Screen Design Brief](screen_capabilities.md), even for read-only entities. If No, stop here; no speculative adapter. If Yes use the following checklist. Review [selection-components](selection-components.md) for product lookup details.

## Choose the existing boundary

| Use | Existing API |
|---|---|
| General entity outside product-specific catalog lookup | [CoreEntityPickerField<T>](../../lib/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart) |
| Product detail or wizard catalog relation | LookupPickerField / LookupSinglePickerField with LookupFieldSpecs; LocalLookupPickerField for feature-owned bounded options |
| Low-level appearance and behavior | [AppEntityPicker<T>](../../lib/app/core/presentation/widgets/app_entity_picker/app_entity_picker_field.dart) behind Core or catalog façade; do not instantiate directly in features |
| Small fixed enum/status only | AppDropdownMenu or AppChipSelect (do not turn a fixed enum into remote lookup); existing SearchableDropdown controls may remain |

The general façade accepts optional AppFieldWidth for semantic form layout; choose medium/full for readable picker labels. It does not fetch or register data by itself. Core accepts options and callbacks; no universal entity registry/service currently connects every new module automatically.

## Mandatory checklist before implementation

- [ ] Identify all consuming modules/routes; name the canonical stable value (ID, not display text) and the owning domain source, repository/use case and DI composition root. Register source/use case/Cubit in its feature DI; use explicit cross-feature integration contract with no Feature-to-Feature implementation imports.
- [ ] For product lookups only: extend CatalogLookupKind + capabilities in `catalog/products/domain/entities/catalog_lookup.dart`, `CatalogLookupRemoteDataSource`, `LookupFieldSpecs`, and `LookupPickerCubit`/picker DI if required. Do not misuse an unrelated CatalogLookupKind for branch, bank, warehouse or currency.
- [ ] For a general entity: define reusable typed option adapter with AppEntityOption(value, label, subtitle/code, keywords, isActive) and provider/query ownership; wire the same source via DI or contract to all consumers. Record the source/route/access and adapter path in the integration impact and Brief. Do not promise a universal registry.
- [ ] Decide label, code, subtitle, search fields (including translated names where available), default sort and stable ordering. Keep display label distinct from persisted ID.
- [ ] Decide single/multi, required/clearable, selected/defaultValues, and selected-ID rehydration. Do not silently clear a missing/old selection.
- [ ] Decide local bounded options vs paged server: isLoading/loadError/onRetry, hasMore/onLoadMore, onSearchChanged/onQueryChanged and filters/sorts; debounce via existing source; avoid stale response and repeated requests.
- [ ] Scope query by access snapshot/branch/tenant, activity, entity class and currency where relevant. Revalidate on parent/branch/currency change; enforce RLS/use-case validation, not local UI filter alone.
- [ ] Represent inactive historical selected items with isActive and inactiveItemLabelKey; don't offer inactive options for new assignment unless domain specifically permits it. Unknown/unavailable ID gets explicit unknownItemLabel and validation; distinguish inaccessible from nonexistent without leaking data.
- [ ] Decide quick create Yes/No/why. If yes, require creation permission separately from lookup permission, open the **same** editor used elsewhere, optionally pass trimmed initialName only for add, return the newly saved ID/option, refresh/merge source, select only on success; cancel changes nothing.
- [ ] Wire quick add via AppEntityQuickAdd and canQuickAdd in the general façade; for product use ProductDetailsQuickAdd, QuickCreateKind, QuickCreateLauncher and AppQuickCreateLauncher (in lib/app/quick_create), add permission to QuickCreatePermissions and handler only for a real supported entity. No AppQuickCreateDialog; no raw create HTTP callback in widget.
- [ ] Verify keyboard, overlay, narrow width, RTL/LTR, no-results/loading/error, selected inactive, filter changes, access revoked, pagination and quick-add cancel/success in every consuming unit. No new direct AppEntityPicker constructor in feature.
- [ ] Link the picker decision into [CRUD recipe](new_crud_feature_recipe.md) and field coverage/integration impact as required by FEATURE_CHECKLIST.

## Source examples

- Catalog: `lib/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart` and `lib/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart`.
- Non-catalog: [CostsScreen](../../lib/app/features/costs/presentation/costs_screen.dart) uses CoreEntityPickerField<int> for currency; [CostsHistoryScreen](../../lib/app/features/costs/presentation/costs_history_screen.dart) uses the façade for target filters. Inspect feature source/permission rather than treating those screens as complete list references.
- [AppQuickCreateLauncher](../../lib/app/quick_create/app_quick_create_launcher.dart) dispatches known kinds to feature editor handlers. Extend current contract only when a real consumer needs it.
