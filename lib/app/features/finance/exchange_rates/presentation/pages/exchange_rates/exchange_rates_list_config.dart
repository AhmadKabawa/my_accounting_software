import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_helpers.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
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
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_card.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_codes_builder.dart';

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
      if (s.isNotEmpty) c.setSort(exchangeRateSortField(s.first.key), s.first.ascending);
    },
    applyTable: (c, s) => c.setSort(exchangeRateSortField(s.key), s.ascending),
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
    currencyLabel: (id) => exchangeRateCurrencyLabel(slot, id),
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
  dataSection: (data) =>
      CrudDataSection<
        ExchangeRate,
        ExchangeRateListQuery,
        ExchangeRatesListCubit
      >(
        data: data,
        labels: _labels,
        icon: AppIcons.trendUp,
        emptyTitleKey: ExchangeRatesKeys.empty,
        emptyDescriptionKey: ExchangeRatesKeys.emptyDescription,
        noResultsTitleKey: ExchangeRatesKeys.noResults,
        noResultsDescriptionKey: ExchangeRatesKeys.noResultsDescription,
        columns: [
          DataTableColumn(
            labelKey: ExchangeRatesKeys.from,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, r) => CurrencyCodesBuilder(
              builder: (_, code) => AppText.raw(code(r.fromCurrencyId)),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.to,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, r) => CurrencyCodesBuilder(
              builder: (_, code) => AppText.raw(code(r.toCurrencyId)),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.rate,
            sortKey: 'rate',
            numeric: true,
            cellBuilder: (ctx, r) => Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppText.raw(r.rate),
                CurrencyCodesBuilder(
                  builder: (_, code) => AppText.raw(
                    '1 ${code(r.fromCurrencyId)} = ${r.rate} ${code(r.toCurrencyId)}',
                  ),
                ),
              ],
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.date,
            sortKey: 'rateDate',
            cellBuilder: (ctx, r) =>
                AppDateText(value: r.rateDate, dateOnly: true),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.source,
            cellBuilder: (ctx, r) => AppBadge(
              label: exchangeRateSourceKey(r.source),
              tone: exchangeRateSourceTone(r.source),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.approved,
            cellBuilder: (ctx, r) => AppBadge(
              label: r.isApproved
                  ? ExchangeRatesKeys.approved
                  : ExchangeRatesKeys.pending,
              tone: r.isApproved ? AppBadgeTone.success : AppBadgeTone.warning,
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.note,
            cellBuilder: (ctx, r) => r.note == null || r.note!.isEmpty
                ? const AppText(CommonKeys.noValue)
                : AppText.raw(r.note!, maxLines: 2),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.createdBy,
            cellBuilder: (ctx, r) => exchangeRateCreatedBy(ctx, r),
          ),
        ],
        extraRowActions: exchangeRateExtraRowActions,
        cardBuilder: (ctx, r) => ExchangeRateCard(r),
      ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
);
