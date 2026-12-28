import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/inventory_models.dart';
import '../../presentation/inventory_keys.dart';
import '../../presentation/routing/inventory_routes.dart';
import '../domain/damaged_stock.dart';
import '../domain/damaged_stock_repository.dart';
import 'damaged_actions.dart';
import 'damaged_cubit.dart';
import 'damaged_keys.dart';

typedef _Slot = CrudSlotContext<DamagedStock, DamagedQuery, DamagedCubit>;

CrudListConfig<DamagedStock, DamagedQuery, DamagedCubit, PagedMutationKind>
damagedListConfig(DamagedCubit Function() create) => CrudListConfig(
  screenId: 'inventory.damaged',
  titleKey: DamagedKeys.title,
  manageAccess: InventoryScope.read,
  searchHintKey: DamagedKeys.search,
  addLabelKey: DamagedKeys.title,
  createCubit: create,
  rowId: (r) => r.key,
  itemLabel: (r) => r.product ?? r.sku ?? '',
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onQueryChanged: (context, query) {
    final uri = Uri(
      path: InventoryRoutes.damaged.path,
      queryParameters: query.parameters.isEmpty ? null : query.parameters,
    );
    if (GoRouterState.of(context).uri != uri) context.replace(uri.toString());
  },
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.inventory,
        onTap: () => context.go(InventoryRoutes.balances.path),
      ),
      const AppBreadcrumbItem(label: DamagedKeys.title),
    ],
  ),
  statsBuilder: (s) => ListQueryStats<String>(
    requestKey: (s.cubit, s.state.query.withPage(1)),
    refreshing: s.state.isRefreshing,
    items: const [
      StatItem(
        labelKey: DamagedKeys.all,
        value: null,
        icon: AppIcons.warehouses,
        tone: AppBadgeTone.neutral,
      ),
      StatItem(
        labelKey: DamagedKeys.matching,
        value: null,
        icon: AppIcons.products,
        tone: AppBadgeTone.info,
      ),
    ],
    loadCounts: () => s.cubit.counts(s.state.query),
  ),
  filterControls: _filters,
  activeFilters: _chips,
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'product', label: InventoryKeys.product),
      FilterBarSortOption(key: 'quantity', label: InventoryKeys.quantity),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (c, sorts) => c.setQuery(
      c.state.query.change(
        sort: sorts.isEmpty
            ? DamagedSort.product
            : DamagedSort.values.byName(sorts.first.key),
        ascending: sorts.firstOrNull?.ascending ?? true,
      ),
    ),
    applyTable: (c, s) => c.setQuery(
      c.state.query.change(
        sort: DamagedSort.values.byName(s.key),
        ascending: s.ascending,
      ),
    ),
  ),
  onPageSizeChanged: (c, size) =>
      c.setQuery(c.state.query.change(pageSize: size)),
  dataSection: _data,
);

List<Widget> _filters(_Slot s) {
  final q = s.state.query;
  final scope = s.cubit.scope;
  final warehouses = damagedWarehouses(scope, const DamagedQuery());
  return [
    CoreEntityPickerField<int>.fromSource(
      label: InventoryKeys.warehouse.tr(context: s.context),
      selected: [if (q.warehouse case final id?) id],
      source: EntityPickerSource(
        unknownItemLabel: CommonKeys.noValue.tr(context: s.context),
        options: [
          for (final w in warehouses)
            if (q.branch == null || q.branch == w.branchId)
              AppEntityOption(value: w.id, label: w.name, code: w.code),
        ],
      ),
      onChanged: (v) => s.cubit.setQuery(q.change(warehouse: (v.firstOrNull,))),
    ),
    CoreEntityPickerField<int>.fromSource(
      label: DamagedKeys.branch.tr(context: s.context),
      selected: [if (q.branch case final id?) id],
      source: EntityPickerSource(
        unknownItemLabel: CommonKeys.noValue.tr(context: s.context),
        options: [
          for (final branch in scope.snapshot?.viewableBranches ?? [])
            if (warehouses.any((w) => w.branchId == branch.id))
              AppEntityOption(value: branch.id, label: branch.name),
        ],
      ),
      onChanged: (v) => s.cubit.setQuery(
        q.change(branch: (v.firstOrNull,), warehouse: (null,)),
      ),
    ),
  ];
}

List<FilterBarFilter> _chips(_Slot s) {
  final q = s.state.query;
  final scope = s.cubit.scope;
  final unknown = CommonKeys.noValue.tr(context: s.context);
  return [
    if (q.warehouse case final id?)
      FilterBarFilter(
        id: 'warehouse',
        label: InventoryKeys.warehouse,
        value: scope.warehouseName(id) ?? unknown,
        onRemove: () => s.cubit.setQuery(q.change(warehouse: (null,))),
      ),
    if (q.branch case final id?)
      FilterBarFilter(
        id: 'branch',
        label: DamagedKeys.branch,
        value:
            scope.snapshot?.viewableBranches
                .where((b) => b.id == id)
                .firstOrNull
                ?.name ??
            unknown,
        onRemove: () => s.cubit.setQuery(q.change(branch: (null,))),
      ),
  ];
}

Widget _data(CrudDataContext<DamagedStock, DamagedQuery, DamagedCubit> d) =>
    CrudDataSection<DamagedStock, DamagedQuery, DamagedCubit>(
      data: d,
      labels: const CrudLabels(edit: DamagedKeys.title),
      icon: AppIcons.warehouses,
      emptyTitleKey: DamagedKeys.empty,
      emptyDescriptionKey: DamagedKeys.emptyDescription,
      noResultsTitleKey: DamagedKeys.noResults,
      noResultsDescriptionKey: DamagedKeys.clearFilters,
      columns: [
        DataTableColumn(
          labelKey: InventoryKeys.product,
          sortKey: 'product',
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, r) => ValueOrDash(value: r.product),
        ),
        DataTableColumn(
          labelKey: DamagedKeys.sku,
          cellBuilder: (_, r) => ValueOrDash(value: r.sku),
        ),
        DataTableColumn(
          labelKey: DamagedKeys.color,
          cellBuilder: (_, r) => ValueOrDash(value: r.color),
        ),
        DataTableColumn(
          labelKey: DamagedKeys.size,
          cellBuilder: (_, r) => ValueOrDash(value: r.size),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.warehouse,
          cellBuilder: (_, r) => ValueOrDash(value: r.warehouseName),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.quantity,
          sortKey: 'quantity',
          numeric: true,
          cellBuilder: (_, r) => AppText.raw(r.available.toString()),
        ),
      ],
      cardBuilder: (context, r) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueOrDash(value: r.product),
          ValueOrDash(value: r.sku),
          if (r.color != null) ...[
            const AppText(DamagedKeys.color),
            ValueOrDash(value: r.color),
          ],
          if (r.size != null) ...[
            const AppText(DamagedKeys.size),
            ValueOrDash(value: r.size),
          ],
          const AppText(InventoryKeys.warehouse),
          ValueOrDash(value: r.warehouseName),
          const AppText(InventoryKeys.quantity),
          AppText.raw(r.available.toString()),
        ],
      ),
      extraRowActions: (context, row) =>
          damagedRowActions(context, row, d.cubit.scope.snapshot, () {
            if (!d.cubit.isClosed) d.cubit.refresh();
          }),
    );
