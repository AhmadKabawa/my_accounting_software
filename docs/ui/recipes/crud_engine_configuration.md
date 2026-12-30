# CRUD engine configuration — companion to recipe

Use only after the [Brief](../screen_capabilities.md) and [CRUD recipe](../new_crud_feature_recipe.md). Names match [CrudListConfig](../../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart), [CrudDataSection](../../../lib/app/core/presentation/widgets/crud_list/crud_data_section.dart), [CrudFlowsConfig](../../../lib/app/core/presentation/widgets/crud_list/crud_flows_config.dart) and [CrudBulkConfig](../../../lib/app/core/presentation/widgets/crud_list/crud_bulk_config.dart).

## Reuse map

| Need | Primary adapter / slot |
|---|---|
| Statistics | feature stats section with ListStatsBar.standard and StatItem (2–4 cards, server values, loading and unavailable); statsBuilder/providersWrapper/onMutated |
| Add label / permission / route | addLabelKey, manageAccess, flows.showEditor or onAdd for no flows |
| Columns and views | CrudDataSection.columns, cardBuilder, gridBuilder; CrudListConfig.viewModes |
| Row operations | CrudLabels + CrudFlowsConfig; special extraRowActions in CrudDataSection |
| Bulk | CrudBulkConfig + optional extraBulkActions; operation resides in Cubit/use case |
| Sort | CrudSortConfig + PagedQuery/data source; keep table and toolbar in sync |
| Paging | Query and Cubit, config.onPageSizeChanged if supported |
| Selection | capabilities.bulkSelection; engine wires mode/permission |
| Status | optional CrudStatusColumnConfig + flows and labels |
| Filters | filterControls, activeFilters, extraFilterControls; engine ListToolbarConfig. Use AppDateRangeField for inclusive date ranges. |
| Empty/content/header extras | emptyStateBuilder, headerExtras; dataSection for genuinely unusual section |
| Image | [image fields](crud_image_fields.md) |

`addMenuEntries` and `addMenuTooltipKey` configure a split create action. Supply a localized title and short description plus an icon on each menu entry. AppMenuEntry.labelArgs fills localized titles with live entity names. `addEnabled` controls the primary action state. `headerExtras` size to their content within the available width. Statistics keep the full width.

## Optional operations

- Set CrudCapabilities with explicit choices: defaults showCount/showAddAction/showRowActions/duplicate/bulkSelection true. Use showCount:false only when reason documented. Engine strips table from view modes on mobile; ensure at least one usable non-table representation, and grid only when renderer exists.
- For entities without active state, omit statusColumn, isActive, activate, deactivate, related CrudLabels, and both bulk activate/deactivate ops. A missing callback/label omits unavailable actions. Delete-only is valid; if a present delete is forbidden for the row, flows.canDelete false keeps it visible but disabled and supply deleteDisabledReason(Key/Args) as appropriate. Do not hide disabled delete with deprecated flag.
- When no editor/CRUD operations exist, omit flows; showAddAction:false or onAdd for separate creation route as appropriate. A read-only list requires no fake save callback. Extra row actions may still be supplied when showRowActions:false; guard their permissions individually.
- For duplicate see [rules](../duplicate_rules.md); bulk config does not implement it.
- Selection mode starts off; engine allows only if permission and capability. IDs reset on exit/query/page/view changes and bulk completion; query/page/view change keeps selection mode. Bulk bar visible at zero selected, actions disabled. Do not duplicate CrudSelectionScope or BulkActionBar wiring in pages.
- BulkMutationUseCase sequential fallback is not a DB transaction; return BulkResult with each failed row/reason, do not claim full success after partial failure. Reject/skip forbidden delete rows and continue permitted rows. Confirm destructive actions with count; handle BulkResultDialog once.
- Use FilterBar sort multi-criteria contract: maxSorts=0 means all options, used fields disabled, maintain direction and criterion priority. Existing panel closes nested chooser only; use filterControlWidth from Core, no custom panel. Preserve active filters and removable search chip.
- Use natural grid tile height with EqualHeightRow (no fixed mainAxisExtent, FittedBox/scaleDown or IntrinsicHeight), overlay selection/actions, ellipsize long names. [Layout](../layout_rules.md).

## Minimal adapter sketch (feature placeholders, not an actual Demo feature)

```dart
final config = CrudListConfig<DemoItem, DemoQuery, DemoCubit, DemoEffect>(
  screenId: 'catalog.demo',
  titleKey: DemoKeys.title,
  manageAccess: DemoPermissions.manage,
  searchHintKey: DemoKeys.search,
  addLabelKey: DemoKeys.add,
  createCubit: () => sl<DemoCubit>(),
  rowId: (item) => item.id,
  itemLabel: (item) => item.name,
  sort: demoSortConfig, breadcrumb: demoBreadcrumb,
  filterControls: (_) => const [], activeFilters: (_) => const [],
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  capabilities: const CrudCapabilities(
    showAddAction: false, showRowActions: false,
    duplicate: false, bulkSelection: false,
  ),
  dataSection: (data) => CrudDataSection(
    data: data, columns: demoColumns, cardBuilder: demoCard,
    icon: AppIcons.catalog, labels: demoLabels,
    emptyTitleKey: DemoKeys.empty, emptyDescriptionKey: DemoKeys.emptyHint,
    noResultsTitleKey: DemoKeys.noResults,
    noResultsDescriptionKey: DemoKeys.noResultsHint,
  ),
);
```

The actual [engine integration test fixture](../../../test/core/presentation/widgets/crud_list/crud_list_screen_test.dart) pumps a real typed CrudListScreen and CrudDataSection; copy its contract, not Demo names. This sketch is not all domain/DI boilerplate.

## Extend centrally only when justified

- Use existing slot first. Add general optional capability only when shared and backward-compatible, with conservative default; current defaults are historical, explicitly configure per Brief.
- New slot needs two actual consumers or strong technical reason, typed/default-null or empty, no imports from features. Keep shared behavior in engine, feature business callback in owner.
- Use a feature widget via existing builder for unique identity card or stats layout. Bypass CrudDataSection only to render genuinely different data inside the shared screen, not to recreate standard statuses and row actions.
- Record change in [CORE_CHANGELOG](../../core/CORE_CHANGELOG.md) and update relevant docs; record missing needs in [Core gaps](../core_gaps.md).

## Review

- Same row IDs in table/cards/grid, page selection and query reset; test allowed/denied mutation, partial bulk, refresh stats after success only.
- When pumping stateful UI repeatedly in width-matrix tests use distinct ValueKey(width) or dispose between sizes. Test only enabled representations. Review actual visual states under text scale (e.g. existing matrix) without claiming a static test proves layout.

- Only an owner-approved exception may use `showSearch: false` or `showStats: false`. Decide `showRefresh` independently in the Brief. Each defaults to true. Hiding search retains filters, sorts, view mode and toolbar actions; hiding toolbar refresh never disables retry or mutation refresh. Hiding stats does not evaluate statsBuilder and leaves headerExtras/count independent.

- Use optional `toolbarViewSelector` for a query-owned record-kind selector above the search controls within the toolbar. `AppTabs` supports `AppTab.selector` label-only tabs; no empty content widgets are required. Use optional `CrudFlowsConfig.canToggleStatus` for a row scope guard applying in both directions. Null preserves existing behavior.

- Set `confirmActivation: true` only if the feature requires confirmation of both status transitions; the standard immediate activation with undo remains the default.

## Grid-only visual lists

Pass only `AppViewMode.grid` in `viewModes` and supply `gridBuilder` on
`CrudDataSection`. A grid-only list takes precedence over restored view preferences.
Optional `gridColumns(context, width)` receives the available grid width after
side panels and padding. Omit it or return a non-positive count to retain the
standard token-based fit. See [Sales Portal S1](../../briefs/sales-portal-S1.md).
