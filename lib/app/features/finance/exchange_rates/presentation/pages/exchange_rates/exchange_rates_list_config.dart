import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/latest_rates_summary.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rates_filter_bar.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_data_section.dart';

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
  itemLabel: (r) => '${r.rate} · ${r.rateDate}',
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
        label: FinanceKeys.title,
        onTap: () => context.go('/finance/currencies'),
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
    itemLabel: (r) => '${r.rate} · ${r.rateDate}',
    labels: _labels,
  ),
  headerExtras: (slot) => const [LatestRatesSummary()],
  onMutated: (context) => context.read<LatestRatesCubit>().load(),
  isMutationEffect: (e) => true,
  dataSection: buildExchangeRatesDataSection,
  viewModes: const [AppViewMode.table, AppViewMode.cards],
);
ExchangeRateSortField _sortField(String key) =>
    key == 'rate' ? ExchangeRateSortField.rate : ExchangeRateSortField.rateDate;
AppKey _sourceKey(String s) => switch (s) {
  'manual' => ExchangeRatesKeys.manual,
  'system' => ExchangeRatesKeys.system,
  'bank' => ExchangeRatesKeys.bank,
  'market' => ExchangeRatesKeys.market,
  _ => ExchangeRatesKeys.system,
};
AppBadgeTone _sourceTone(String s) => switch (s) {
  'manual' => AppBadgeTone.info,
  'system' => AppBadgeTone.neutral,
  'bank' => AppBadgeTone.success,
  'market' => AppBadgeTone.warning,
  _ => AppBadgeTone.neutral,
};
String _currencyLabel(
  CrudSlotContext<ExchangeRate, ExchangeRateListQuery, ExchangeRatesListCubit>
  slot,
  int id,
) => slot.context.read<CurrencyOptionsCubit>().state.byId(id)?.code ?? '…';
Widget _createdBy(BuildContext context, ExchangeRate r) {
  final id = r.createdBy;
  if (id == null || id.isEmpty) return const AppText(CommonKeys.noValue);
  return AppText.raw(id.length > 8 ? id.substring(0, 8) : id);
}

Future<void> _openSimilarRate(BuildContext context, ExchangeRate rate) async {
  final saved = await showExchangeRateEditor(
    context,
    seed: rate,
    duplicate: true,
  );
  if (!context.mounted || saved == null) return;
  await context.read<ExchangeRatesListCubit>().onSaved();
  await context.read<LatestRatesCubit>().load();
}
