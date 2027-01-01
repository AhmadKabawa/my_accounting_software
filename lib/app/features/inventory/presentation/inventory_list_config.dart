part of 'inventory_page.dart';

typedef _Slot = CrudSlotContext<StockRow, InventoryQuery, InventoryCubit>;
typedef _Data = CrudDataContext<StockRow, InventoryQuery, InventoryCubit>;
CrudListConfig<StockRow, InventoryQuery, InventoryCubit, PagedMutationKind>
inventoryConfig(
  InventoryCubit Function() create,
  StockLookups options,
  int? variant,
) => CrudListConfig(
  screenId: variant == null ? 'inventory.balances' : 'inventory.history',
  titleKey: variant == null ? InventoryKeys.title : InventoryKeys.history,
  manageAccess: InventoryScope.read,
  searchHintKey: variant == null
      ? InventoryKeys.searchStock
      : InventoryKeys.searchHistory,
  addLabelKey: InventoryKeys.title,
  createCubit: create,
  rowId: (r) => r['product_balance'] is StockProductBalance
      ? ('product', r['product_id'] as int)
      : r['id'] ??
            r['transfer_item_id'] ??
            '${r['variant_id']}:${r['warehouse_id']}',
  itemLabel: (r) =>
      (r['product_name'] ??
              options.productName(
                options.variant(r['variant_id'] as int)?.product,
              ) ??
              r['variant_name'] ??
              '')
          .toString(),
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    optionsForState: (q, cubit) => [
      if (variant == null)
        const FilterBarSortOption(key: 'product', label: InventoryKeys.product)
      else
        const FilterBarSortOption(key: 'date', label: InventoryKeys.date),
      if (q.tab == StockTab.balances &&
          cubit.state.result?.items.firstOrNull?['product_balance']
              is StockProductBalance)
        const FilterBarSortOption(
          key: 'variantCount',
          label: InventoryKeys.variantCount,
        )
      else
        const FilterBarSortOption(
          key: 'quantity',
          label: InventoryKeys.quantity,
        ),
    ],
    maxSorts: 1,
    current: (q) => [
      if (q.sort case final sort?) FilterBarSort(sort.name, q.ascending),
    ],
    tableKey: (q) =>
        q.sort?.name ??
        (q.history
            ? 'date'
            : q.tab == StockTab.transit
            ? 'date'
            : 'product'),
    tableAscending: (q) =>
        q.sort == null ? !q.history && q.tab != StockTab.transit : q.ascending,
    apply: (cubit, sorts) {
      final sort = sorts.firstOrNull;
      cubit.setSort(sort?.key, sort?.ascending ?? true);
    },
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  statsBuilder: _inventoryCounts,
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: InventoryKeys.title,
        onTap: variant == null
            ? null
            : () => context.go(InventoryRoutes.balances.path),
      ),
      if (variant != null)
        const AppBreadcrumbItem(label: InventoryKeys.history),
    ],
  ),
  toolbarViewSelector: variant == null
      ? (slot) => AppTabs(
          selectedIndex: slot.state.query.tab.index,
          tabs: [
            const AppTab.selector(label: InventoryKeys.balances),
            AppTab(
              label: InventoryKeys.low,
              child: const SizedBox.shrink(),
              count: slot.cubit.lowCount,
            ),
            const AppTab.selector(label: InventoryKeys.transit),
          ],
          onChanged: (i) => _changeStockTab(slot, StockTab.values[i]),
        )
      : null,
  headerExtras: (slot) => [
    if (variant != null) ...[
      AppText.raw(options.productName(options.variant(variant)?.product) ?? ''),
      AppText.raw(
        '${options.variant(variant)?.displayName ?? ''} ${options.variant(variant)?.sku ?? ''}',
      ),
      if (slot.cubit.summary != null)
        AppText.raw(
          '${InventoryKeys.available.tr(context: slot.context)}: ${slot.cubit.summary}',
        ),
      if (slot.cubit.summaryUnavailable || slot.cubit.costsUnavailable) ...[
        InlineBanner(
          messageKey: slot.cubit.summaryUnavailable
              ? slot.cubit.costsUnavailable
                    ? InventoryKeys.historyDetailsUnavailable
                    : InventoryKeys.historySummaryUnavailable
              : InventoryKeys.historyCostsUnavailable,
          variant: InlineBannerVariant.warning,
        ),
        AppButton(
          CommonKeys.retry,
          variant: AppButtonVariant.outlined,
          onPressed: slot.state.isInitialLoading || slot.state.isRefreshing
              ? null
              : slot.cubit.refresh,
        ),
      ],
    ] else ...[
      const AppText(InventoryKeys.scoped),
      ..._inventoryActions(slot),
    ],
  ],
  filterControls: (slot) => _filters(slot, options, variant),
  activeFilters: (slot) => _chips(slot, options),
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.change(pageSize: size)),
  dataSection: _data,
);
List<Widget> _filters(_Slot slot, StockLookups options, int? variant) {
  final q = slot.state.query;
  return [
    CoreEntityPickerField<int>(
      label: InventoryKeys.warehouse.tr(context: slot.context),
      selected: q.warehouse == null ? const [] : [q.warehouse!],
      options: [
        for (final w in slot.cubit.scope.warehouses)
          AppEntityOption(value: w.id, label: w.name, code: w.code),
      ],
      onChanged: (v) => slot.cubit.setQuery(
        q.change(warehouse: v.firstOrNull, clearWarehouse: v.isEmpty),
      ),
    ),
    if (variant == null) ...[
      CoreEntityPickerField<int>(
        label: InventoryKeys.product.tr(context: slot.context),
        selected: q.product == null ? const [] : [q.product!],
        options: [
          for (final p in options.products)
            AppEntityOption(value: p.id, label: p.name),
        ],
        onChanged: (v) => slot.cubit.setQuery(
          q.change(
            product: v.firstOrNull,
            clearProduct: v.isEmpty,
            clearVariant: true,
          ),
        ),
      ),
      if (q.warehouse != null && slot.cubit.scope.ids(q).contains(q.warehouse))
        WarehouseProductPicker(
          key: ValueKey((q.warehouse, q.product, slot.cubit.scope)),
          catalog: slot.cubit.picker, warehouse: q.warehouse, enabled: true,
          label: InventoryKeys.variant.tr(context: slot.context), product: q.product,
          selected: q.variant, selectedLabel: q.variant == null ? null : options.variant(q.variant!)?.displayName,
          onVariant: (v) => slot.cubit.setQuery(q.change(variant: v, clearVariant: v == null)),
        )
      else CoreEntityPickerField<int>(
        label: InventoryKeys.variant.tr(context: slot.context),
        selected: q.variant == null ? const [] : [q.variant!],
        options: [
          for (final v in options.variants.where(
            (v) => q.product == null || v.product == q.product,
          ))
            AppEntityOption(value: v.id, label: v.displayName, code: v.sku),
        ],
        onChanged: (v) => slot.cubit.setQuery(
          q.change(variant: v.firstOrNull, clearVariant: v.isEmpty),
        ),
      ),
      AppSwitch(
        labelKey: InventoryKeys.damaged,
        value: q.damaged,
        onChanged: (v) => slot.cubit.setQuery(q.change(damaged: v)),
      ),
    ],
  ];
}

List<FilterBarFilter> _chips(_Slot s, StockLookups options) {
  final q = s.state.query;
  return [
    if (q.warehouse != null)
      FilterBarFilter(
        id: 'warehouse',
        label: InventoryKeys.warehouse,
        value: s.cubit.scope.warehouseName(q.warehouse) ?? '',
        onRemove: () => s.cubit.setQuery(q.change(clearWarehouse: true)),
      ),
    if (q.product != null)
      FilterBarFilter(
        id: 'product',
        label: InventoryKeys.product,
        value: options.productName(q.product) ?? '',
        onRemove: () =>
            s.cubit.setQuery(q.change(clearProduct: true, clearVariant: true)),
      ),
    if (!q.history && q.variant != null)
      FilterBarFilter(
        id: 'variant',
        label: InventoryKeys.variant,
        value: options.variant(q.variant!)?.sku ?? '',
        onRemove: () => s.cubit.setQuery(q.change(clearVariant: true)),
      ),
    if (q.damaged)
      FilterBarFilter(
        id: 'damaged',
        label: InventoryKeys.damaged,
        value: InventoryKeys.damaged.tr(context: s.context),
        onRemove: () => s.cubit.setQuery(q.change(damaged: false)),
      ),
  ];
}

void _changeStockTab(_Slot slot, StockTab tab) {
  final query = slot.state.query;
  if (tab == query.tab) return;
  slot.cubit.setQuery(
    query.change(
      tab: tab,
      clearSort:
          query.sort == StockSort.variantCount ||
          tab == StockTab.balances && query.sort == StockSort.quantity,
    ),
  );
}
