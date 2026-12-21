import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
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
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_effect.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_route_items.dart';
import 'package:accounting_software/app/features/costs/presentation/widgets/cost_record_cells.dart';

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
      searchHintKey: CostsKeys.searchHint,
      addLabelKey: CostsKeys.editCost,
      createCubit: () => sl<CostsHistoryCubit>(),
      rowId: (row) => row.id,
      itemLabel: _targetName,
      capabilities: const CrudCapabilities(
        showStats: false,
        showSearch: false,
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
      filterControls: _filterControls,
      activeFilters: _activeFilters,
      onPageSizeChanged: (cubit, size) => cubit.setPageSize(size),
      dataSection: (data) => CrudDataSection(
        data: data,
        columns: _columns,
        labels: const CrudLabels(edit: CostsKeys.editCost),
        cardBuilder: (context, row) => costRecordCard(context, row, _columns),
        icon: AppIcons.sale,
        emptyTitleKey: CostsKeys.historyEmpty,
        emptyDescriptionKey: CostsKeys.historyEmptyDescription,
        noResultsTitleKey: CostsKeys.historyNoResults,
        noResultsDescriptionKey: CostsKeys.clearFiltersHint,
      ),
    );

typedef _HistorySlot =
    CrudSlotContext<CostAdjustment, CostsHistoryQuery, CostsHistoryCubit>;

List<Widget> _filterControls(_HistorySlot slot) => [
  _filter(
    slot.cubit,
    (context, query) => CoreEntityPickerField<String>.fromSource(
      label: CostsKeys.targetType.tr(context: context),
      source: EntityPickerSource(
        options: [
          for (final type in const ['VARIANT', 'PRODUCT'])
            AppEntityOption(
              value: type,
              label: _targetType(type).tr(context: context),
            ),
        ],
      ),
      selected: [?query.targetType],
      onChanged: (values) => slot.cubit.setTargetType(values.firstOrNull),
    ),
  ),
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
  final type = query.targetType;
  final from = query.from;
  final to = query.to;
  return [
    if (type != null)
      FilterBarFilter(
        id: 'targetType',
        label: CostsKeys.targetType,
        value: _targetType(type).tr(context: slot.context),
        onRemove: () => slot.cubit.setTargetType(null),
      ),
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

CostsKeys _targetType(String type) => switch (type) {
  'VARIANT' => CostsKeys.variantTarget,
  'PRODUCT' => CostsKeys.productTarget,
  _ => CostsKeys.unknownTarget,
};

String _targetName(CostAdjustment row) => row.targetName ?? '#${row.targetId}';

final _columns = <DataTableColumn<CostAdjustment>>[
  DataTableColumn(
    labelKey: CostsKeys.targetId,
    priority: DataTableColumnPriority.primary,
    flex: 2,
    cellBuilder: (_, row) =>
        AppText.raw(_targetName(row), type: AppTextType.titleSmall),
  ),
  DataTableColumn(
    labelKey: CostsKeys.date,
    cellBuilder: (_, row) => AppDateText(value: row.createdAt),
  ),
  DataTableColumn(
    labelKey: CostsKeys.targetType,
    cellBuilder: (_, row) => AppText(_targetType(row.targetType)),
  ),
  DataTableColumn(
    labelKey: CostsKeys.oldCost,
    numeric: true,
    cellBuilder: (_, row) => _baseAmount(row, row.oldCostBase),
  ),
  DataTableColumn(
    labelKey: CostsKeys.newCost,
    numeric: true,
    cellBuilder: (_, row) => _baseAmount(row, row.newCostBase),
  ),
  DataTableColumn(
    labelKey: CostsKeys.inputCost,
    numeric: true,
    cellBuilder: (_, row) => costAmount(
      row.inputCost,
      currencyId: row.inputCurrencyId,
      decimalPlaces: row.inputCurrencyDecimalPlaces,
      increment: row.inputCurrencyRoundingIncrement,
      method: row.inputCurrencyRoundingMethod,
      code: row.inputCurrencyCode,
    ),
  ),
  DataTableColumn(
    labelKey: CostsKeys.reason,
    flex: 2,
    cellBuilder: (_, row) => ValueOrDash(value: row.reason),
  ),
];

Widget _baseAmount(CostAdjustment row, String? value) => costAmount(
  value,
  currencyId: 0,
  decimalPlaces: row.baseCurrencyDecimalPlaces,
  increment: row.baseCurrencyRoundingIncrement,
  method: row.baseCurrencyRoundingMethod,
);
