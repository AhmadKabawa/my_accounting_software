# AppDataTable: الشكل — دليل Core

[العودة إلى الفهرس](../CORE_USAGE.md)

## AppDataTable: الشكل

- الجداول الموضوعة داخل تمرير الصفحة يمكنها تمرير `pinFirstColumn: true` لتثبيت العمود الأول وتمكين التمرير الأفقي عند الحاجة. مرّر `selectionListenable` مع `readSelectedIds` إذا كانت الشاشة تدير التحديد في كائن مشترك. تظل قائمة الصفوف ودفعاتها مملوكة للشاشة.
- اجمع `FilterBar.searchSuffix` و`searchPanel` عندما يفتح زر بجانب البحث أداة إدخال إضافية. يملك المستدعي حالة الفتح وقيمة البحث.
- تقبل شرائح `AppChipSelect` خيار `small: true` للّوحات المدمجة. يمكن تثبيت زر التنفيذ أسفل `AppDetailsPanel` بتمريره في `footer` ووضع التمرير داخل الجسم المرن.

يُعرض الجدول داخل سطح بحواف مدوّرة وإطار رفيع (`DataTableStyle.radius/border`)، بترويسة هادئة (`surfaceContainerLow`) وإبراز عند المرور على الصف (`rowHover`)، والترقيم خارج الإطار. كل القيم من `DataTableStyle`؛ لا تلوّن الجدول من الميزة.


## اختيار اللون وتسميات الألوان ونغمات الأيقونات

Use the [EntityPicker contract](../../ui/entity_picker.md) for new entity selection; SearchableDropdown guidance below is compatibility-only.

- `AppColorPicker` لتعديل قيمة HEX مع null؛ استخدم `onInputChanged` إذا احتاج النموذج التحقق من النص الخام غير المكتمل، و`onChanged` للقيمة الصالحة. يحافظ على alpha الحالي عند تعديل RGB يدوياً أو اختيار preset، ويستبدله عند إدخال RGBA صريح؛ `AppColorSwatch` للعرض فقط. عند استخدام `onTap` في swatch قابل للاختيار، مرّر `semanticLabel` غير فارغ.
- `ColorNameResolver` اقتراح محلي تقريبي للاسم، وليس بديلاً عن قيمة HEX ولا مصدراً للبيانات.
- `AppIconTone`: `danger` للحذف/التعطيل/الخطر، `success` للتفعيل/النجاح، `warning` للتحذير، `info` للمعلومة، `primary` للإضافة، و`neutral` للتعديل/العرض/الثانوي. لا تمرر `color:` إلى AppIcon داخل Features.
- `SearchableDropdown`: استخدم `mode: SearchableDropdownMode.panel` لحقل يعرض القيمة الحالية ويفتح لوحة بحث مستقلة؛ يظهر خيار «الكل» (null) افتراضياً أولاً على desktop والهاتف، ويمكن تخصيص تسميته عبر `allOptionLabel`. تظهر علامة ✓ للقيمة المختارة، ويغلق الاختيار اللوحة فوراً. البحث يبدأ فارغاً عند كل فتح، والأسهم/Enter/Esc تعمل داخل اللوحة. أبقِ `SearchableDropdownMode.autocomplete` الافتراضي للحقول ذات البحث البعيد أو التي تعتمد عقد RawAutocomplete الحالي؛ `filterLocally: false` و`onQueryChanged` يبقيان مملوكين لمصدر البيانات. لا تضع debounce للفلترة داخل FilterBar؛ مالك البيانات/Cubit يتولى debounce. FilterBar يرسل البحث مباشرة (والـ debounce مسؤولية Cubit).

## نمط شاشة قائمة (SaaS)

```dart
CrudListScreen(config: featureListConfig)
```

يمر المحرك عبر ListPageTemplate وAppPageBody ويملك الحشوة والتمرير والـ ViewModeCubit. استخدم [وصفة CRUD](../../ui/new_crud_feature_recipe.md) و[عقد الإعداد](../../ui/recipes/crud_engine_configuration.md). لا تستخدم ListPageTemplate مباشرة لقائمة تقليدية.

## CRUD list-page composition

Use CrudListScreen and its typed config instead of recreating statistics, add buttons, or empty/no-results conditions in a feature. The following lower-level slots describe the engine's internal composition, not permission for feature pages to instantiate ListPageTemplate directly:

- Describe search, filters, sort, view modes, and refresh with `ListToolbarConfig` passed to `ListPageTemplate.toolbar`.
- Supply summary tiles as `ListStatsBar<F>` with `StatItem<F>` values via `ListPageTemplate.stats`.
- Supply a `ListAddAction` to `ListPageTemplate.addAction`; pass the same action to `CrudEmptyState.addAction` when the data section owns its empty state.
- Compute `hasActiveFilters` once in the owning section and pass it to `CrudEmptyState`. The widget selects empty/no-results copy and omits the create action when filters are active.
- Keep every user-visible label as an `AppKey`; the feature owns its permission and callbacks.

See [List page template](../../ui/list_page_template.md) for the preferred-slot table and a compact example.


## Paged CRUD list cubit

Use `PagedListCubit<T, Q, E>` when a list needs the shared request lifecycle, search debounce, pagination, refresh retention, and delete-page recovery. Implement the domain query with `PagedQuery<Q>` from `core/foundation/types/paged_query.dart`; it requires search, page, pageSize, hasActiveFilters, withSearch, withPage, and cleared. The cubit also retains its immutable `initialQuery`; use it only for restoring original presentation defaults, not as mutable list state. Keep this contract in Foundation so Domain does not depend on Presentation.

For list ordering, store criteria in `SortCriteria<Field>` from `core/foundation/types/sort_criteria.dart`, rather than separate primary-field/direction state. Use `SortCriteria.of([...])` to build an ordered unique list; `replaceField` preserves direction, `promote` preserves remaining criteria, and filter/search query copies should leave the criteria unchanged. Map the full list to server order terms and append a stable unique key such as `id` last.

`paged_list/paged_result.dart` exposes `PagedResult<T>` as an alias of the existing `core/foundation/types/paginated_result.dart` `PaginatedResult<T>`. Reuse that result type; do not create a parallel page model.

A feature cubit supplies:
- `fetch(query)` and `deleteItem(item)`
- optional `beforeDelete(item)` for feature-specific validation
- `deletedMessageKey` and `buildMutationEffect(kind)`
- feature-specific filters/sorting and other mutations

Use the protected `applyQueryAndLoad(query)` helper for filter/sort changes, `runMutation(...)` for status-like mutations that flash and reload, and `reloadAfterMutation(kind)` for create/update notifications. See `BrandsListCubit` for the feature adapter.


## CRUD lists: selection, bulk actions and confirmations

Import CrudSelectionScope, CrudBulkActions, and the feature's key enum. Use CrudSelectionScope<T> around the feature table. The feature supplies rows, row ID, ListSelectionCubit, server-authoritative permission, feature-specific bulk mutations, and table builder. Core owns page selection, access checking and the shared action bar:

```dart
CrudSelectionScope<Brand>(
  rows: rows,
  rowId: (brand) => brand.id,
  selection: cubit.selection,
  permission: Permissions.masterData.manage,
  actionsBuilder: (selected) => CrudBulkActions.statusAndDelete<Brand>(
    context: context,
    permission: Permissions.masterData.manage,
    selected: selected,
    itemLabel: (brand) => brand.name,
    activateLabelKey: BrandsKeys.bulkActivate,
    deactivateLabelKey: BrandsKeys.bulkDeactivate,
    deleteLabelKey: BrandsKeys.bulkDelete,
    deactivateTitleKey: BrandsKeys.bulkDeactivateTitle,
    deactivateMessageKey: BrandsKeys.bulkDeactivateMessage,
    deleteTitleKey: BrandsKeys.bulkDeleteTitle,
    deleteMessageKey: BrandsKeys.bulkDeleteMessage,
    onActivate: cubit.bulkActivate,
    onDeactivate: cubit.bulkDeactivate,
    onDelete: cubit.bulkDelete,
  ),
  builder: (context, selectedIds, onSelectionChanged) => FeatureTable(
    selectedIds: selectedIds,
    onSelectionChanged: onSelectionChanged,
  ),
)
```

CrudBulkActions owns the single result-dialog call. Complete success shows only the success flash; partial or complete failure is reported by the result dialog only. Bulk requests are sequential, not a transaction. Keep selection limited to the current page; recommend at most 50 records per batch (100 is the configured page-size ceiling and should be reserved for light operations).

CrudConfirmations.delete uses the shared critical delete confirmation; CrudConfirmations.status activates immediately and confirms deactivation. Feature Cubits own all mutations and failure mapping.

### Per-row delete explanations and optional grids

`CrudFlowsConfig<T, C>` can provide a row-specific `deleteDisabledReason` (`AppKey? Function(T)`) and optional interpolation args (`Map<String, String>? Function(T)`). A non-null row-specific key takes precedence over the fixed `deleteDisabledReasonKey`; use `CommonKeys.deleteBlockedInUse` for a confirmed usage block and `CommonKeys.deleteBlockedUsageUnknown` when the check could not be completed. The disabled icon action carries the explanation in its tooltip and semantics.

For bulk delete, `BulkResultDialog` preserves the `BulkResult` contract and shows success/skipped counts with expandable per-item reasons. It uses the “because in use” summary only if every failure carries `CommonKeys.deleteBlockedInUse`; mixed or unknown failures use the general failure summary rather than asserting an unverified cause.

`CrudDataSection.gridBuilder` is nullable. Without a builder, `AppDataView` omits grid from its supported modes and falls back to a supported display. `CrudListConfig.viewModes` separately controls the toolbar switcher; if a screen has no grid builder, its config must omit `AppViewMode.grid` there as well.
