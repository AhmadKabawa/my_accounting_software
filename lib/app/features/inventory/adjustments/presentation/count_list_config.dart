part of 'count_list_page.dart';

CrudListConfig<StockAdjustment, CountQuery, CountListCubit, PagedMutationKind>
countListConfig(CountListCubit Function() create) => CrudListConfig(
  screenId: 'inventory.adjustments',
  titleKey: CountKeys.title,
  manageAccess: CountScope.write,
  searchHintKey: CountKeys.search,
  addLabelKey: CountKeys.add,
  createCubit: create,
  rowId: (r) => r.id,
  itemLabel: (r) => r.number,
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  addEnabled: (s) => s.cubit.scope.writable.isNotEmpty,
  onAdd: (context) async {
    final cubit = context.read<CountListCubit>();
    await context.push(
      InventoryRoutes.newAdjustmentPath(cubit.state.query.warehouse),
    );
    if (!cubit.isClosed) await cubit.refresh();
  },
  breadcrumb: (context) => countBreadcrumb(context),
  statsBuilder: _stats,
  filterControls: countFilters,
  activeFilters: countChips,
  onPageSizeChanged: (c, size) =>
      c.setQuery(c.state.query.change(pageSize: size)),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: CountKeys.date),
      FilterBarSortOption(key: 'number', label: CountKeys.number),
      FilterBarSortOption(key: 'status', label: CountKeys.status),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (c, s) => c.setQuery(
      c.state.query.change(
        sort: s.isEmpty
            ? AdjustmentOrder.date
            : AdjustmentOrder.values.byName(s.first.key),
        ascending: s.firstOrNull?.ascending ?? false,
      ),
    ),
    applyTable: (c, s) => c.setQuery(
      c.state.query.change(
        sort: AdjustmentOrder.values.byName(s.key),
        ascending: s.ascending,
      ),
    ),
  ),
  dataSection: _data,
);

Widget _stats(CountSlot s) {
  final q = s.state.query;
  return ListQueryStats<String>(
    requestKey: (s.cubit, q.change(clearStatus: true, page: 1)),
    refreshing: s.state.isRefreshing,
    selected: q.status ?? 'ALL',
    onSelected: s.cubit.setStatus,
    items: const [
      StatItem(
        labelKey: CountKeys.all,
        value: null,
        icon: AppIcons.checklist,
        filter: 'ALL',
        tone: AppBadgeTone.info,
      ),
      StatItem(
        labelKey: CountKeys.draft,
        value: null,
        icon: AppIcons.edit,
        filter: 'DRAFT',
        tone: AppBadgeTone.neutral,
      ),
      StatItem(
        labelKey: CountKeys.posted,
        value: null,
        icon: AppIcons.check,
        filter: 'POSTED_ORIGINAL',
        tone: AppBadgeTone.success,
      ),
      StatItem(
        labelKey: CountKeys.reversed,
        value: null,
        icon: AppIcons.checklist,
        filter: 'REVERSED',
        tone: AppBadgeTone.info,
      ),
    ],
    loadCounts: () => s.cubit.stats(q),
  );
}

Widget _data(CrudDataContext<StockAdjustment, CountQuery, CountListCubit> d) {
  Future<void> open(BuildContext context, StockAdjustment r) async {
    await context.push(InventoryRoutes.adjustmentPath(r.id));
    if (!d.cubit.isClosed) await d.cubit.refresh();
  }

  return CrudDataSection<StockAdjustment, CountQuery, CountListCubit>(
    data: d,
    labels: const CrudLabels(edit: CountKeys.edit),
    icon: AppIcons.checklist,
    emptyTitleKey: CountKeys.empty,
    emptyDescriptionKey: CountKeys.empty,
    noResultsTitleKey: CountKeys.noResults,
    noResultsDescriptionKey: CountKeys.clearFilters,
    columns: [
      DataTableColumn(
        labelKey: CountKeys.number,
        sortKey: 'number',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => AppText.raw(r.number),
      ),
      DataTableColumn(
        labelKey: CountKeys.date,
        sortKey: 'date',
        cellBuilder: (_, r) => AppDateText(value: r.date, dateOnly: true),
      ),
      DataTableColumn(
        labelKey: CountKeys.warehouse,
        cellBuilder: (_, r) =>
            AppText.raw(d.cubit.scope.warehouseName(r.warehouse)),
      ),
      DataTableColumn(
        labelKey: CountKeys.reason,
        cellBuilder: (_, r) => AppText(CountKeys.reasonKey(r.reason)),
      ),
      DataTableColumn(
        labelKey: CountKeys.itemCount,
        numeric: true,
        cellBuilder: (_, r) => AppText.raw(r.itemCount.toString()),
      ),
      DataTableColumn(
        labelKey: CountKeys.status,
        sortKey: 'status',
        cellBuilder: (_, r) => countStatus(r),
      ),
      DataTableColumn(
        labelKey: CountKeys.creator,
        cellBuilder: (_, r) => r.creator == null
            ? const AppText(CommonKeys.noValue)
            : AppText.raw(r.creator!),
      ),
    ],
    cardBuilder: (_, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(r.number),
        countStatus(r),
        AppText.raw(d.cubit.scope.warehouseName(r.warehouse)),
        AppText(CountKeys.reasonKey(r.reason)),
        AppDateText(value: r.date, dateOnly: true),
        AppText.raw(r.itemCount.toString()),
      ],
    ),
    onRowTap: (r) {
      final c = d.context;
      if (c != null) open(c, r);
    },
    extraRowActions: (context, r) => [
      AppRowAction(
        icon: AppIcons.visibility,
        labelKey: CountKeys.open,
        onPressed: () => open(context, r),
      ),
      if (r.draft && d.cubit.scope.operates(r.warehouse))
        AppRowAction(
          icon: AppIcons.delete,
          labelKey: CountKeys.delete,
          destructive: true,
          onPressed: () async {
            await showConfirmDialog(
              context,
              titleKey: CountKeys.delete,
              messageKey: CountKeys.confirmDelete,
              severity: ConfirmDialogSeverity.warning,
              onConfirm: () async {
                final result = await d.cubit.delete(r);
                return result.fold<AppKey?>((f) => f.messageKey, (_) => null);
              },
            );
          },
        ),
    ],
  );
}
