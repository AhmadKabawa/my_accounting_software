import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment_scope.dart';
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_effect.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_route_items.dart';
import 'package:accounting_software/app/features/costs/presentation/widgets/cost_record_cells.dart';

part 'costs_history_columns.part.dart';

final costsHistoryListConfig =
    CrudListConfig<
      CostAdjustment,
      CostsHistoryQuery,
      CostsHistoryCubit,
      CostsListEffect
    >(
      screenId: 'pricing.costs-history',
      titleKey: CostsKeys.historyTitle,
      manageAccess: Permissions.costs.manage,
      searchHintKey: CostsKeys.productIdFilter,
      addLabelKey: CostsKeys.editCost,
      createCubit: () => sl<CostsHistoryCubit>(),
      rowId: (row) => row.id,
      itemLabel: _targetName,
      capabilities: const CrudCapabilities(
        showSearch: true,
        showAddAction: false,
        showRowActions: false,
        duplicate: false,
        bulkSelection: false,
      ),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      breadcrumb: (context) => AppBreadcrumb(
        items: [
          AppBreadcrumbItem(
            label: CostsKeys.title,
            onTap: () => context.go(CostsRoutes.costs.path),
          ),
          const AppBreadcrumbItem(label: CostsKeys.historyTitle),
        ],
      ),
      sort: CrudSortConfig(
        current: (_) => const [],
        tableKey: (_) => null,
        tableAscending: (_) => false,
        apply: (_, _) {},
        applyTable: (_, _) {},
      ),
      statsBuilder: _periodCounts,
      filterControls: _filterControls,
      activeFilters: _activeFilters,
      onPageSizeChanged: (cubit, size) => cubit.setPageSize(size),
      dataSection: (data) => AppMoneyDisplayBatch(
        kind: AppMoneyBatchKind.book,
        amounts: const [],
        child:
            CrudDataSection<
              CostAdjustment,
              CostsHistoryQuery,
              CostsHistoryCubit
            >(
              data: data,
              columns: _columns,
              onRowTap: (CostAdjustment row) {
                final context = data.context;
                if (context == null ||
                    row.productId == null ||
                    row.variantIds.isEmpty ||
                    !sl.isRegistered<ProductTaskLauncher>())
                  return;
                sl<ProductTaskLauncher>().open(
                  context,
                  productId: row.productId!,
                  moduleId: 'cost',
                  scope: row.variantIds,
                  historyOnly: true,
                );
              },
              labels: const CrudLabels(edit: CostsKeys.editCost),
              cardBuilder: (context, row) =>
                  costRecordCard(context, row, _columns),
              icon: AppIcons.sale,
              emptyTitleKey: CostsKeys.historyEmpty,
              emptyDescriptionKey: CostsKeys.historyEmptyDescription,
              noResultsTitleKey: CostsKeys.historyNoResults,
              noResultsDescriptionKey: CostsKeys.clearFiltersHint,
            ),
      ),
    );

typedef _HistorySlot =
    CrudSlotContext<CostAdjustment, CostsHistoryQuery, CostsHistoryCubit>;

List<Widget> _filterControls(_HistorySlot slot) => [
  _filter(
    slot.cubit,
    (_, query) => AppDatePickerField(
      label: CostsKeys.dateFrom,
      value: query.from,
      lastDate: query.to,
      clearable: true,
      onChanged: (value) =>
          slot.cubit.setDateRange(from: value, to: slot.cubit.state.query.to),
    ),
  ),
  _filter(
    slot.cubit,
    (_, query) => AppDatePickerField(
      label: CostsKeys.dateTo,
      value: query.to,
      firstDate: query.from,
      clearable: true,
      onChanged: (value) =>
          slot.cubit.setDateRange(from: slot.cubit.state.query.from, to: value),
    ),
  ),
];

Widget _filter(
  CostsHistoryCubit cubit,
  Widget Function(BuildContext, CostsHistoryQuery) builder,
) =>
    BlocSelector<
      CostsHistoryCubit,
      PagedListState<CostAdjustment, CostsHistoryQuery>,
      CostsHistoryQuery
    >(bloc: cubit, selector: (state) => state.query, builder: builder);

List<FilterBarFilter> _activeFilters(_HistorySlot slot) {
  final query = slot.state.query;
  final from = query.from;
  final to = query.to;
  return [
    if (from != null)
      FilterBarFilter(
        id: 'from',
        label: CostsKeys.dateFrom,
        value: DateOnly.format(slot.context, from),
        onRemove: () => slot.cubit.setDateRange(to: to),
      ),
    if (to != null)
      FilterBarFilter(
        id: 'to',
        label: CostsKeys.dateTo,
        value: DateOnly.format(slot.context, to),
        onRemove: () => slot.cubit.setDateRange(from: from),
      ),
  ];
}

String _targetName(CostAdjustment row) => row.targetName ?? '#${row.targetId}';

Widget _periodCounts(_HistorySlot slot) {
  final q = slot.state.query;
  final today = DateTime.now().toUtc().add(AppDateFormatter.syriaOffset);
  final first = DateTime(today.year, today.month);
  final periods = [
    (first, DateTime(today.year, today.month + 1, 0)),
    (
      DateTime(today.year, today.month - 1),
      DateTime(today.year, today.month, 0),
    ),
  ];
  final current = periods.indexWhere(
    (period) => period.$1 == q.from && period.$2 == q.to,
  );
  return ListQueryStats<int>(
    requestKey: (slot.cubit, q.search, q.from, q.to, first),
    refreshing: slot.state.isRefreshing,
    selected: current < 0 ? null : current,
    items: const [
      StatItem(
        labelKey: DatePickerKeys.thisMonth,
        value: null,
        icon: AppIcons.calendar,
        tone: AppBadgeTone.info,
        filter: 0,
      ),
      StatItem(
        labelKey: DatePickerKeys.previousMonth,
        value: null,
        icon: AppIcons.calendar,
        tone: AppBadgeTone.neutral,
        filter: 1,
      ),
    ],
    loadCounts: () => slot.cubit.periodCounts(q, periods),
    onSelected: (index) {
      final (from, to) = periods[index];
      slot.cubit.setDateRange(
        from: current == index ? null : from,
        to: current == index ? null : to,
      );
    },
  );
}
