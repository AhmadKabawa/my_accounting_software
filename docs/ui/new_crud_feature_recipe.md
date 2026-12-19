# New CRUD feature recipe

Mandatory for conventional flat entity lists; use the same engine for flat read-only lists. Follow actual Brands/Colors structure; do not copy their enabled capabilities indiscriminately. Keep feature fields, query policy, validation and access in the owning feature; shared list mechanics in Core.

## Preflight — before any Dart

1. Follow [AGENTS](../../AGENTS.md), read [screen type decision](screen_type_decision.md), then write [Screen Design Brief](screen_capabilities.md): every capability Yes/No with reason. Include field coverage, integration impact and permissions. Disable unwanted engine defaults explicitly.
2. Check the actual source and consumers of Core APIs in [CORE_MAP](../architecture/CORE_MAP.md). Check [enforcement](enforcement.md) before sizing files. Do not bypass the engine with AppDataView or ListPageTemplate directly.
3. For any create/edit, follow the [central editor](editors.md); if duplicate Yes, complete [field duplication policy](duplicate_rules.md). Decide [EntityPicker registration](entity_picker.md) for every entity, even when No.
4. Follow [layout rules](layout_rules.md); record missing shared capabilities in [core_gaps](core_gaps.md). Any Core API/behavior new/changed/removed/deprecated requires [CORE_CHANGELOG](../core/CORE_CHANGELOG.md) entry and affected documentation update in the same change, or the change is incomplete.

## Recommended feature structure (only required files)

```text
lib/app/features/<owner>/<feature>/
  domain/entity/<feature>.dart, <feature>_draft.dart, <feature>_list_query.dart
  domain/repository/  (or repositories/ per owning feature)
  domain/usecase/
  data/datasource/ and repository/
  presentation/
    cubit/<feature>_list/, <feature>_form/, <feature>_stats/
    dialogs/<feature>_editor_dialog.dart
    localization/<feature>_keys.dart
    <feature>_list_config.dart
    pages/<feature>_screen.dart
    sections/<feature>_stats_section.dart
    widgets/<feature>_card.dart, <feature>_grid_tile.dart,
      <feature>_status_badge.dart, <feature>_filter_bar.dart
  di/ and presentation/routing/
```

## Implementation checklist

- [ ] Define entity/draft and PagedQuery with search, page/pageSize, active filter detection, clear and sort criteria. Keep query and backend order/paging aligned; stable tie-break, latest request wins.
- [ ] Implement repository/source, use cases and shared IApiClient; no new Dio. Read server contract, validate feature rules and permissions.
- [ ] List Cubit extends PagedListCubit: use shared load/search debounce/page/refresh/delete/mutation effects/selection/runBulk. Supply fetch, required deleteItem/deletedMessageKey/buildMutationEffect as appropriate; don't invent deletion for read-only entity.
- [ ] If stats Yes: wire ListStatsBar/StatItem through statsBuilder + feature stats Cubit/provider; refresh only on confirmed relevant mutations. Only clickable stats that really filter.
- [ ] Wire typed CrudListConfig: identity, query and permissions, search hint, breadcrumb, sort, filterControls/activeFilters and dataSection. Set viewModes and CrudCapabilities based on Brief. Use CrudDataSection for column definitions, optional status, card/grid renderers and standard states/action composition. Same row ID across views.
- [ ] Use thin page `CrudListScreen(config: featureListConfig)`. Engine owns ListPageTemplate, FilterBar, ListToolbarConfig, ViewModeCubit, states and selection wiring. Do not rebuild those in the feature.
- [ ] Wire only supported operations in CrudFlowsConfig and CrudBulkConfig, localized labels + permission, row guards and callbacks. Keep one mechanism per purpose; [engine configuration](recipes/crud_engine_configuration.md) explains optional operations/extension slots.
- [ ] Implement centralized feature editor only if required; invoke same launcher from list/detail/picker. Never show an action with no backend operation. Follow picker checklist first.
- [ ] For remote stats, image support or a special renderer, follow the Brief; see [image fields](recipes/crud_image_fields.md) only if required.
- [ ] Register feature source/repository/use cases/list/form/stats Cubits in owning DI; call init from composition root. Add route descriptors to lib/app/routing/route_registry.dart and route/screen builder in app_go_router.dart (verify current registration), AppKey enum and values to key_registry.dart.
- [ ] Test implemented query/filter/sort/page/select operations, permissions, mutation partial/failure, duplicate seeds and editor dirty. Review chosen views, narrow/desktop, RTL/LTR, light/dark, loading/error/empty and no permission. Use [visual checklist](layout_rules.md).

## Actual references

- [BrandsScreen](../../lib/app/features/catalog/brands/presentation/pages/brands_screen.dart) + [brandsListConfig](../../lib/app/features/catalog/brands/presentation/brands_list_config.dart).
- [ColorsScreen](../../lib/app/features/catalog/colors/presentation/pages/colors_screen.dart) + [colorsListConfig](../../lib/app/features/catalog/colors/presentation/colors_list_config.dart).
- [CrudListScreen](../../lib/app/core/presentation/widgets/crud_list/crud_list_screen.dart), [CrudListConfig](../../lib/app/core/presentation/widgets/crud_list/crud_list_config.dart), [CrudDataSection](../../lib/app/core/presentation/widgets/crud_list/crud_data_section.dart).
- [Engine test fixture](../../test/core/presentation/widgets/crud_list/crud_list_screen_test.dart), [data section test](../../test/core/presentation/widgets/crud_list/crud_data_section_test.dart).

Both reference configs disable duplicate currently; decide on the entity, not by copying defaults. A feature config is the primary adapter, **not** a promise that a new domain field or action touches one file only. The usable typed engine example and specific config slots are in [engine configuration](recipes/crud_engine_configuration.md).

## Split before line limits

Use [enforcement](enforcement.md): *_list_config.dart <=250; pages/widgets/sections/dialogs <=300 on current integration source, not the old 250 presentation gate. Prefer splitting responsibilities before hitting limits (cell/renderers to widgets, typed shared behavior to Core if justified). Never rename an oversized file to avoid the guard.

No direct ListPageTemplate construction for flat lists. No extra capabilities merely because a different screen uses them. Stop and resolve any missing shared API rather than creating an alternate engine.

- In the Brief decide search, refresh and stats independently; set the corresponding `CrudCapabilities.showSearch/showRefresh/showStats` only when the decision is No. Keep the error retry path enabled. See [configuration](recipes/crud_engine_configuration.md).
