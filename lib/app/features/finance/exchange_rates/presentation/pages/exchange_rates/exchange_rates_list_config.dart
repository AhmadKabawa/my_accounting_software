import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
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
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_equation.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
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
                  builder: (_, code) => ExchangeRateEquation(
                    from: code(r.fromCurrencyId),
                    rate: r.rate,
                    to: code(r.toCurrencyId),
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
              label: _sourceKey(r.source),
              tone: _sourceTone(r.source),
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
            cellBuilder: (ctx, r) => _createdBy(ctx, r),
          ),
        ],
        extraRowActions: (context, r) {
          final cubit = context.read<ExchangeRatesListCubit>();
          final access = context.read<AccessCubit>();
          final canManage = access.can(Permissions.fxRates.manage);
          final canManual = access.can(Permissions.fxRates.manual);
          if (!canManage && !canManual) return const [];
          final options = context.read<CurrencyOptionsCubit>().state;
          final from = options.byId(r.fromCurrencyId),
              to = options.byId(r.toCurrencyId);
          final allowedSimilar = r.source == 'manual' ? canManual : canManage;
          final canCopy =
              allowedSimilar && from?.isActive == true && to?.isActive == true;
          return [
            if (!r.isApproved)
              AppRowAction(
                icon: AppIcons.check,
                labelKey: ExchangeRatesKeys.approve,
                onPressed: canManage
                    ? () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          titleKey: ExchangeRatesKeys.approveTitle,
                          messageKey: ExchangeRatesKeys.approveMessage,
                        );
                        if (!confirmed || !context.mounted) return;
                        await cubit.approve(r);
                      }
                    : null,
                disabledReasonKey: ExchangeRatesKeys.managePermission,
              ),
            if (r.isApproved)
              AppRowAction(
                icon: AppIcons.block,
                labelKey: ExchangeRatesKeys.stop,
                onPressed: canManage
                    ? () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          titleKey: ExchangeRatesKeys.stopTitle,
                          messageKey: ExchangeRatesKeys.stopMessage,
                        );
                        if (!confirmed || !context.mounted) return;
                        await cubit.stop(r);
                      }
                    : null,
                disabledReasonKey: ExchangeRatesKeys.managePermission,
              ),
            AppRowAction(
              icon: AppIcons.copy,
              labelKey: ExchangeRatesKeys.similar,
              onPressed: canCopy
                  ? () {
                      _openSimilarRate(context, r);
                    }
                  : null,
              disabledReasonKey: !allowedSimilar
                  ? (r.source == 'manual'
                        ? ExchangeRatesKeys.manualPermission
                        : ExchangeRatesKeys.managePermission)
                  : ExchangeRatesKeys.activeCurrencies,
            ),
          ];
        },
        cardBuilder: (ctx, r) => ExchangeRateCard(r),
      ),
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
) => slot.context.read<CurrencyOptionsCubit>().state.byId(id)?.code ??
    CommonKeys.noValue.tr(context: slot.context);
// The list currently displays the first eight UUID characters. A user-name
// lookup source is still needed before replacing this identifier.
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
