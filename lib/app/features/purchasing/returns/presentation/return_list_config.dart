import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/purchase_return.dart';
import '../domain/return_access.dart';
import '../domain/return_query.dart';
import 'return_list_cubit.dart';
import 'routing/returns_routes.dart';
import 'widgets/return_filters.dart';
import 'widgets/return_values.dart';

typedef ReturnSlot =
    CrudSlotContext<PurchaseReturn, ReturnQuery, ReturnListCubit>;

CrudListConfig<PurchaseReturn, ReturnQuery, ReturnListCubit, PagedMutationKind>
returnListConfig(
  ReturnListCubit Function() create, {
  required bool showAdd,
}) => CrudListConfig(
  screenId: 'purchasing.returns',
  titleKey: ReturnKeys.title,
  manageAccess: ReturnAccess.write,
  searchHintKey: ReturnKeys.search,
  addLabelKey: ReturnKeys.add,
  createCubit: create,
  rowId: (r) => r.id,
  itemLabel: (r) => r.number,
  capabilities: CrudCapabilities(
    showAddAction: showAdd,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  addEnabled: (s) => _canAdd(s.cubit.scope),
  addMenuEntries: (s) => !s.cubit.scope.can(ReturnAccess.costs)
      ? const []
      : [
          AppMenuEntry(
            label: ReturnKeys.add,
            description: ReturnKeys.description,
            icon: AppIcons.add,
            onSelected: () =>
                _open(s.context, s.cubit, ReturnsRoutes.newPath()),
          ),
        ],
  headerExtras: (s) => [
    if (s.canManage &&
        s.cubit.scope.can(ReturnAccess.costs) &&
        !_canAdd(s.cubit.scope))
      const AppText(ReturnKeys.branchDenied),
  ],
  onAdd: (context) =>
      _open(context, context.read<ReturnListCubit>(), ReturnsRoutes.newPath()),
  onQueryChanged: (context, query) {
    final uri = Uri(
      path: ReturnsRoutes.list.path,
      queryParameters: query.parameters.isEmpty ? null : query.parameters,
    );
    if (GoRouterState.of(context).uri != uri) context.replace(uri.toString());
  },
  breadcrumb: (context) => ReturnsRoutes.breadcrumb(context),
  statsBuilder: _stats,
  filterControls: returnFilters,
  activeFilters: returnChips,
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: ReturnKeys.date),
      FilterBarSortOption(key: 'number', label: ReturnKeys.number),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (c, sorts) => c.setQuery(
      c.state.query.change(
        sort: sorts.isEmpty
            ? ReturnSort.date
            : ReturnSort.values.byName(sorts.first.key),
        ascending: sorts.firstOrNull?.ascending ?? false,
      ),
    ),
    applyTable: (c, sort) => c.setQuery(
      c.state.query.change(
        sort: ReturnSort.values.byName(sort.key),
        ascending: sort.ascending,
      ),
    ),
  ),
  onPageSizeChanged: (c, size) =>
      c.setQuery(c.state.query.change(pageSize: size)),
  dataSection: _data,
);

bool _canAdd(ReturnAccess scope) =>
    scope.canWrite &&
    scope.can(ReturnAccess.invoiceRead) &&
    scope.branches.any((b) => scope.warehouses(b.id).isNotEmpty);

Future<void> _open(
  BuildContext context,
  ReturnListCubit cubit,
  String path,
) async {
  await context.push(path);
  if (!cubit.isClosed) await cubit.refresh();
}

Widget _stats(ReturnSlot s) {
  final q = s.state.query;
  final base = q.change(status: (null,));
  return ListQueryStats<String>(
    requestKey: (s.cubit, base),
    refreshing: s.state.isRefreshing,
    selected: q.status?.code ?? 'ALL',
    onSelected: (value) => s.cubit.setQuery(
      q.change(
        status: (
          value == 'ALL' || value == q.status?.code
              ? null
              : ReturnStatus.decode(value),
        ),
      ),
    ),
    items: const [
      StatItem(
        labelKey: ReturnKeys.all,
        value: null,
        icon: AppIcons.purchase,
        tone: AppBadgeTone.neutral,
        filter: 'ALL',
      ),
      StatItem(
        labelKey: ReturnKeys.draft,
        value: null,
        icon: AppIcons.edit,
        filter: 'DRAFT',
        tone: AppBadgeTone.neutral,
      ),
      StatItem(
        labelKey: ReturnKeys.posted,
        value: null,
        icon: AppIcons.check,
        filter: 'POSTED',
        tone: AppBadgeTone.success,
      ),
    ],
    loadCounts: () => s.cubit.counts(base),
  );
}

Widget _data(CrudDataContext<PurchaseReturn, ReturnQuery, ReturnListCubit> d) {
  final scope = d.cubit.scope;
  String? branch(PurchaseReturn r) =>
      scope.branches.where((b) => b.id == r.branch).firstOrNull?.name;
  Widget date(PurchaseReturn r) => AppDateText(value: r.date, dateOnly: true);
  final costs = scope.can(ReturnAccess.costs);
  return CrudDataSection<PurchaseReturn, ReturnQuery, ReturnListCubit>(
    data: d,
    labels: const CrudLabels(edit: ReturnKeys.add),
    icon: AppIcons.purchase,
    emptyTitleKey: ReturnKeys.empty,
    emptyDescriptionKey: ReturnKeys.description,
    noResultsTitleKey: ReturnKeys.noResults,
    noResultsDescriptionKey: ReturnKeys.search,
    columns: [
      DataTableColumn(
        labelKey: ReturnKeys.number,
        sortKey: 'number',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => AppText.raw(r.number),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.invoice,
        cellBuilder: (_, r) => ValueOrDash(value: r.invoiceNumber),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.supplier,
        cellBuilder: (_, r) => ValueOrDash(value: r.supplier),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.branch,
        cellBuilder: (_, r) => ValueOrDash(value: branch(r)),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.date,
        sortKey: 'date',
        cellBuilder: (_, r) => date(r),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.settlement,
        cellBuilder: (_, r) => AppText(settlementLabel(r.settlement)),
      ),
      DataTableColumn(
        labelKey: ReturnKeys.status,
        cellBuilder: (_, r) => returnStatus(r.status),
      ),
      if (costs)
        DataTableColumn(
          labelKey: ReturnKeys.total,
          numeric: true,
          cellBuilder: (_, r) =>
              returnAmount(r.amount, r.currencyCode, saved: true),
        ),
    ],
    cardBuilder: (context, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(r.number),
        returnStatus(r.status),
        ReturnField(ReturnKeys.invoice, ValueOrDash(value: r.invoiceNumber)),
        ReturnField(ReturnKeys.supplier, ValueOrDash(value: r.supplier)),
        ReturnField(ReturnKeys.branch, ValueOrDash(value: branch(r))),
        ReturnField(ReturnKeys.date, date(r)),
        ReturnField(
          ReturnKeys.settlement,
          AppText(settlementLabel(r.settlement)),
        ),
        if (costs)
          ReturnField(
            ReturnKeys.total,
            returnAmount(r.amount, r.currencyCode, saved: true),
          ),
      ],
    ),
    onRowTap: (r) {
      if (d.context case final context?)
        _open(context, d.cubit, ReturnsRoutes.detailPath(r.id));
    },
  );
}
