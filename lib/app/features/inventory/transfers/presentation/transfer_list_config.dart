part of 'transfer_list_page.dart';

CrudListConfig<StockTransfer, TransferQuery, TransferListCubit, PagedMutationKind>
transferListConfig(TransferListCubit Function() create) => CrudListConfig(
  screenId: 'inventory.transfers',
  titleKey: TransferKeys.title,
  manageAccess: TransferScope.write,
  searchHintKey: TransferKeys.number,
  addLabelKey: TransferKeys.add,
  createCubit: create,
  rowId: (r) => r.id,
  itemLabel: (r) => r.number,
  capabilities: const CrudCapabilities(
    showRowActions: false, duplicate: false, bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  addEnabled: (s) => s.cubit.scope.writable.isNotEmpty,
  headerExtras: (s) => [
    if (s.canManage && s.cubit.scope.writable.isEmpty)
      const AppText(TransferFailureKeys.warehouseDenied),
  ],
  onAdd: (context) async {
    final c = context.read<TransferListCubit>();
    await context.push(InventoryRoutes.newTransferPath(from: c.state.query.from));
    if (!c.isClosed) await c.refresh();
  },
  onQueryChanged: (context, q) {
    final uri = Uri(path: InventoryRoutes.transfers.path, queryParameters: q.uriParameters.isEmpty ? null : q.uriParameters);
    if (GoRouterState.of(context).uri != uri) context.replace(uri.toString());
  },
  breadcrumb: transferBreadcrumb,
  statsBuilder: _stats,
  filterControls: transferFilters,
  activeFilters: transferChips,
  onPageSizeChanged: (c, size) => c.setQuery(c.state.query.change(pageSize: size)),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: TransferKeys.date),
      FilterBarSortOption(key: 'number', label: TransferKeys.number),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (c, s) => c.setQuery(c.state.query.change(
      sort: s.isEmpty ? TransferSort.date : TransferSort.values.byName(s.first.key),
      ascending: s.firstOrNull?.ascending ?? false,
    )),
    applyTable: (c, s) => c.setQuery(c.state.query.change(
      sort: TransferSort.values.byName(s.key), ascending: s.ascending,
    )),
  ),
  dataSection: _data,
);

Widget _stats(TransferSlot s) {
  final q = s.state.query;
  return ListQueryStats<String>(
    requestKey: (s.cubit, q.change(clearStatus: true, page: 1)),
    refreshing: s.state.isRefreshing,
    selected: q.status?.code ?? 'ALL',
    onSelected: (value) => s.cubit.setQuery(
      value == 'ALL' || value == q.status?.code
        ? q.change(clearStatus: true)
        : q.change(status: TransferStatus.decode(value)),
    ),
    items: const [
      StatItem(labelKey: TransferKeys.draft, value: null, icon: AppIcons.edit, filter: 'DRAFT', tone: AppBadgeTone.neutral),
      StatItem(labelKey: TransferKeys.approved, value: null, icon: AppIcons.check, filter: 'APPROVED', tone: AppBadgeTone.info),
      StatItem(labelKey: TransferKeys.transit, value: null, icon: AppIcons.warehouses, filter: 'IN_TRANSIT', tone: AppBadgeTone.info),
      StatItem(labelKey: TransferKeys.received, value: null, icon: AppIcons.checklist, filter: 'RECEIVED', tone: AppBadgeTone.success),
    ],
    loadCounts: () => s.cubit.stats(q),
  );
}

Widget _data(CrudDataContext<StockTransfer, TransferQuery, TransferListCubit> d) {
  final scope = d.cubit.scope;
  Widget date(StockTransfer r) => r.requestedAt == null
      ? const AppText(TransferKeys.unavailable)
      : AppDateText(value: r.requestedAt!, dateOnly: true);
  return CrudDataSection<StockTransfer, TransferQuery, TransferListCubit>(
    data: d,
    labels: const CrudLabels(edit: TransferKeys.edit),
    icon: AppIcons.warehouses,
    emptyTitleKey: TransferKeys.empty,
    emptyDescriptionKey: TransferKeys.empty,
    noResultsTitleKey: TransferKeys.noResults,
    noResultsDescriptionKey: TransferKeys.clearFilters,
    columns: [
      DataTableColumn(labelKey: TransferKeys.number, sortKey: 'number', priority: DataTableColumnPriority.primary, cellBuilder: (_, r) => AppText.raw(r.number)),
      DataTableColumn(labelKey: TransferKeys.from, cellBuilder: (_, r) => transferValue(scope.warehouseName(r.from))),
      DataTableColumn(labelKey: TransferKeys.to, cellBuilder: (_, r) => transferValue(scope.warehouseName(r.to))),
      DataTableColumn(labelKey: TransferKeys.status, cellBuilder: (_, r) => transferStatus(r.status)),
      DataTableColumn(labelKey: TransferKeys.items, numeric: true, cellBuilder: (_, r) => transferValue(r.itemCount)),
      DataTableColumn(labelKey: TransferKeys.date, sortKey: 'date', cellBuilder: (_, r) => date(r)),
    ],
    cardBuilder: (context, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(r.number), transferStatus(r.status),
        const AppText(TransferKeys.from), transferValue(scope.warehouseName(r.from)),
        const AppText(TransferKeys.to), transferValue(scope.warehouseName(r.to)),
        const AppText(TransferKeys.items), transferValue(r.itemCount), date(r),
      ],
    ),
    onRowTap: (r) async {
      final context = d.context;
      if (context == null) return;
      await context.push(InventoryRoutes.transferPath(r.id));
      if (!d.cubit.isClosed) await d.cubit.refresh();
    },
  );
}
