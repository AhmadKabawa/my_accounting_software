import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/dialogs/currency_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/widgets/currencies_filter_bar.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/widgets/currency_card.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/widgets/currency_status_badge.dart';

const _labels = CrudLabels(
  edit: CurrenciesKeys.edit,
  activate: CurrenciesKeys.activate,
  deactivate: CurrenciesKeys.deactivate,
  deactivateConfirmationTitle: CurrenciesKeys.deactivateTitle,
  deactivateConfirmationMessage: CurrenciesKeys.deactivateMessage,
);
CrudListConfig<
  Currency,
  CurrencyListQuery,
  CurrenciesListCubit,
  CurrenciesListEffect
>
get currenciesListConfig => CrudListConfig(
  screenId: 'finance.currencies',
  titleKey: CurrenciesKeys.title,
  manageAccess: Permissions.finance.manage,
  searchHintKey: CurrenciesKeys.search,
  addLabelKey: CurrenciesKeys.add,
  createCubit: () => sl<CurrenciesListCubit>(),
  rowId: (c) => c.id,
  itemLabel: (c) => c.name,
  sort: CrudSortConfig<CurrencyListQuery, CurrenciesListCubit>(
    options: CurrenciesFilterBar.sortOptions,
    current: (q) => [FilterBarSort(q.sortField.name, q.sortAscending)],
    tableKey: (q) => q.sortField.name,
    tableAscending: (q) => q.sortAscending,
    apply: (c, s) => _applySorts(c, s),
    applyTable: (c, s) => c.setSort(_field(s.key), s.ascending),
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<CurrencyStatusFilter>(
      requestKey: (slot.cubit, q.search, q.countryId),
      selected: q.status,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: CurrenciesKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: CurrencyStatusFilter.active,
        ),
        StatItem(
          labelKey: CurrenciesKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: CurrencyStatusFilter.inactive,
        ),
      ],
      loadCounts: () => slot.cubit.counts(q),
      onSelected: (value) => slot.cubit.setStatus(
        q.status == value ? CurrencyStatusFilter.all : value,
      ),
    );
  },
  filterControls: (slot) => CurrenciesFilterBar.controls(
    slot.context,
    slot.state.query,
    onStatusChanged: slot.cubit.setStatus,
    onCountryChanged: slot.cubit.setCountryId,
  ),
  activeFilters: (slot) => CurrenciesFilterBar.activeFilters(
    slot.context,
    slot.state.query,
    onSearchChanged: slot.cubit.searchChanged,
    onStatusChanged: slot.cubit.setStatus,
    onCountryChanged: slot.cubit.setCountryId,
    countryName: _countryLabel(slot),
  ),
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.finance,
        onTap: () => context.go(FinanceRoutes.overview.path),
      ),
      const AppBreadcrumbItem(label: CurrenciesKeys.title),
    ],
  ),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  flows: CrudFlowsConfig<Currency, CurrenciesListCubit>(
    showEditor: (context, {item, duplicate = false}) async {
      final id = await showCurrencyEditor(context, currency: item);
      return id != null;
    },
    onSaved: (c, {required isNew}) => c.onSaved(isNew: isNew),
    itemLabel: (c) => c.name,
    labels: _labels,
    activate: (c, item) => c.activate(item),
    deactivate: (c, item) => c.deactivate(item),
    isActive: (c) => c.isActive,
  ),
  dataSection: (data) =>
      CrudDataSection<Currency, CurrencyListQuery, CurrenciesListCubit>(
        data: data,
        labels: _labels,
        icon: AppIcons.cash,
        emptyTitleKey: CurrenciesKeys.empty,
        emptyDescriptionKey: CurrenciesKeys.emptyDescription,
        noResultsTitleKey: CurrenciesKeys.noResults,
        noResultsDescriptionKey: CurrenciesKeys.noResultsDescription,
        columns: [
          DataTableColumn(
            labelKey: CurrenciesKeys.code,
            sortKey: 'code',
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, c) => AppText.raw(c.code),
          ),
          DataTableColumn(
            labelKey: CurrenciesKeys.name,
            sortKey: 'name',
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, c) => AppText.raw(c.name),
          ),
          DataTableColumn(
            labelKey: CurrenciesKeys.symbol,
            cellBuilder: (ctx, c) => c.symbol == null
                ? const AppText(CommonKeys.noValue)
                : AppText.raw(c.symbol!),
          ),
          DataTableColumn(
            labelKey: CurrenciesKeys.country,
            cellBuilder: (ctx, c) => c.countryName == null
                ? const AppText(CommonKeys.noValue)
                : AppText.raw(c.countryName!),
          ),
          DataTableColumn(
            labelKey: CurrenciesKeys.decimalPlaces,
            cellBuilder: (ctx, c) => AppText.raw(c.decimalPlaces.toString()),
          ),
          DataTableColumn(
            labelKey: CurrenciesKeys.base,
            cellBuilder: (ctx, c) => c.isBase
                ? const AppBadge(
                    label: CurrenciesKeys.base,
                    tone: AppBadgeTone.info,
                  )
                : const SizedBox.shrink(),
          ),
        ],
        statusColumn: CrudStatusColumnConfig<Currency>(
          labelKey: CurrenciesKeys.status,
          isActive: (c) => c.isActive,
          canToggleStatus: (c) => !c.isBase,
          badgeBuilder: (ctx, c) => CurrencyStatusBadge(c),
        ),
        cardBuilder: (ctx, c) => CurrencyCard(c),
      ),
);
void _applySorts(CurrenciesListCubit c, List<FilterBarSort> sorts) {
  if (sorts.isEmpty) return;
  c.setSort(_field(sorts.first.key), sorts.first.ascending);
}

CurrencySortField _field(String key) => switch (key) {
  'name' => CurrencySortField.name,
  'createdAt' => CurrencySortField.createdAt,
  _ => CurrencySortField.code,
};

String? _countryLabel(
  CrudSlotContext<Currency, CurrencyListQuery, CurrenciesListCubit> slot,
) {
  final id = slot.state.query.countryId;
  if (id == null) return null;
  for (final c in slot.context.read<CountryPickerCubit>().state.options) {
    if (c.id == id) return c.name;
  }
  return id.toString();
}
