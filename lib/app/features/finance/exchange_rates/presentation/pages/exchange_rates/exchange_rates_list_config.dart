import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/latest_rates_summary.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rates_filter_bar.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rates_list_data_section.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

const _labels = CrudLabels(edit: ExchangeRatesKeys.add);
CrudListConfig<
  ExchangeRate,
  ExchangeRateListQuery,
  ExchangeRatesListCubit,
  ExchangeRatesListEffect
>
get exchangeRatesListConfig => CrudListConfig(
  screenId: 'finance.exchangeRates',
  titleKey: ExchangeRatesKeys.title,
  manageAccess: Permission.anyOf([
    Permissions.fxRates.manage,
    Permissions.fxRates.manual,
  ]),
  searchHintKey: ExchangeRatesKeys.search,
  addLabelKey: ExchangeRatesKeys.add,
  createCubit: () => sl<ExchangeRatesListCubit>(),
  rowId: (r) => r.id,
  itemLabel: (r) => '${formatFxRate(r.rate)} · ${r.rateDate}',
  sort: CrudSortConfig<ExchangeRateListQuery, ExchangeRatesListCubit>(
    options: ExchangeRatesFilterBar.sortOptions,
    current: (q) => [FilterBarSort(q.sortField.name, q.sortAscending)],
    tableKey: (q) => q.sortField.name,
    tableAscending: (q) => q.sortAscending,
    apply: (c, s) {
      if (s.isNotEmpty) c.setSort(_sortField(s.first.key), s.first.ascending);
    },
    applyTable: (c, s) => c.setSort(_sortField(s.key), s.ascending),
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<ExchangeRateApprovalFilter>(
      requestKey: (
        slot.cubit,
        q.search,
        q.fromCurrencyId,
        q.toCurrencyId,
        q.source,
        q.dateFrom,
        q.dateTo,
      ),
      selected: q.approval,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: ExchangeRatesKeys.approved,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: ExchangeRateApprovalFilter.approved,
        ),
        StatItem(
          labelKey: ExchangeRatesKeys.pending,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: ExchangeRateApprovalFilter.pending,
        ),
      ],
      loadCounts: () => slot.cubit.counts(q),
      onSelected: (value) => slot.cubit.setApproval(
        q.approval == value ? ExchangeRateApprovalFilter.all : value,
      ),
    );
  },
  filterControls: (slot) => ExchangeRatesFilterBar.controls(
    slot.context,
    slot.state.query,
    onFromChanged: slot.cubit.setFrom,
    onToChanged: slot.cubit.setTo,
    onSourceChanged: slot.cubit.setSource,
    onApprovalChanged: slot.cubit.setApproval,
    onDateFromChanged: slot.cubit.setDateFrom,
    onDateToChanged: slot.cubit.setDateTo,
  ),
  activeFilters: (slot) => ExchangeRatesFilterBar.activeFilters(
    slot.context,
    slot.state.query,
    onSearchChanged: slot.cubit.searchChanged,
    onFromChanged: slot.cubit.setFrom,
    onToChanged: slot.cubit.setTo,
    onSourceChanged: slot.cubit.setSource,
    onApprovalChanged: slot.cubit.setApproval,
    onDateFromChanged: slot.cubit.setDateFrom,
    onDateToChanged: slot.cubit.setDateTo,
    currencyLabel: (id) => _currencyLabel(slot, id),
  ),
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.finance,
        onTap: () => context.go(FinanceRoutes.overview.path),
      ),
      const AppBreadcrumbItem(label: ExchangeRatesKeys.title),
    ],
  ),
  capabilities: const CrudCapabilities(
    showAddAction: true,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  flows: CrudFlowsConfig<ExchangeRate, ExchangeRatesListCubit>(
    showEditor: (context, {item, duplicate = false}) async {
      final id = await showExchangeRateEditor(
        context,
        seed: item,
        duplicate: duplicate,
      );
      return id != null;
    },
    onSaved: (c, {required isNew}) => c.onSaved(),
    itemLabel: (r) => '${formatFxRate(r.rate)} · ${r.rateDate}',
    labels: _labels,
  ),
  headerExtras: (slot) => const [LatestRatesSummary()],
  onMutated: (context) => context.read<LatestRatesCubit>().load(),
  isMutationEffect: (e) => true,
  dataSection: (data) => exchangeRatesDataSection(data, labels: _labels),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
);
ExchangeRateSortField _sortField(String key) =>
    key == 'rate' ? ExchangeRateSortField.rate : ExchangeRateSortField.rateDate;
String _currencyLabel(
  CrudSlotContext<ExchangeRate, ExchangeRateListQuery, ExchangeRatesListCubit>
  slot,
  int id,
) =>
    slot.context.read<CurrencyOptionsCubit>().state.byId(id)?.code ??
    CommonKeys.noValue.tr(context: slot.context);
