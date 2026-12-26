import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';

import '../../presentation/routing/inventory_routes.dart';
import '../domain/count_query.dart';
import '../domain/stock_adjustment.dart';
import '../data/count_repository.dart';
import 'count_filters.dart';
import 'count_keys.dart';
import 'count_list_cubit.dart';

typedef CountSlot =
    CrudSlotContext<StockAdjustment, CountQuery, CountListCubit>;

class CountListPage extends StatelessWidget {
  const CountListPage({
    super.key,
    required this.repository,
    required this.access,
    required this.messages,
  });
  final CountRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      final scope = CountScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead)
        return DetailPageTemplate(
          titleKey: CountKeys.title,
          sections: const [],
          state: state.isReady ? AppPageState.error : AppPageState.loading,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      return BlocProvider.value(
        key: ValueKey(state.snapshot),
        value: access,
        child:
            CrudListScreen<
              StockAdjustment,
              CountQuery,
              CountListCubit,
              PagedMutationKind
            >(
              config: countListConfig(
                () => CountListCubit(repository, access, messages),
              ),
            ),
      );
    },
  );
}

AppBreadcrumb countBreadcrumb(BuildContext context, {bool detail = false}) =>
    AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: CountKeys.title,
          onTap: detail
              ? () => context.go(InventoryRoutes.adjustments.path)
              : null,
        ),
        if (detail) const AppBreadcrumbItem(label: CountKeys.detail),
      ],
    );

Widget countStatus(StockAdjustment a) => Wrap(
  children: [
    AppBadge(
      label: CountKeys.statusKey(a.status),
      tone: switch (a.status) {
        'POSTED' => AppBadgeTone.success,
        'REVERSED' => AppBadgeTone.info,
        _ => AppBadgeTone.neutral,
      },
    ),
    if (a.reversalOf != null)
      const AppBadge(label: CountKeys.reversal, tone: AppBadgeTone.info),
  ],
);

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
