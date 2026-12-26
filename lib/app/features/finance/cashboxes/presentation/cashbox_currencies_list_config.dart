import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_controls.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/dialogs/cashbox_currency_editor.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

CrudListConfig<
  CashboxCurrency,
  CashboxQuery,
  CashboxCurrenciesCubit,
  PagedMutationKind
>
cashboxCurrenciesListConfig(
  Cashbox cashbox,
  CashboxCurrenciesCubit Function() create,
  VoidCallback back, {
  required bool canWrite,
}) => CrudListConfig(
  screenId: 'finance.cashbox_accounts',
  titleKey: CashboxKeys.currencies,
  manageAccess: Permission.anyOf([
    Permissions.finance.manage,
    Permissions.pos.manage,
  ]),
  addLabelKey: CashboxKeys.newCurrency,
  searchHintKey: CashboxKeys.searchCurrencies,
  sort: CrudSortConfig<CashboxQuery, CashboxCurrenciesCubit>(
    options: const [
      FilterBarSortOption(key: 'name', label: CashboxKeys.currencyName),
      FilterBarSortOption(key: 'currencyCode', label: CashboxKeys.currencyCode),
    ],
    maxSorts: 1,
    current: (q) => [
      for (final order in q.sort.criteria)
        FilterBarSort(order.field.name, order.ascending),
    ],
    tableKey: (q) => q.sort.criteria.first.field.name,
    tableAscending: (q) => q.sort.criteria.first.ascending,
    apply: (cubit, sorts) {
      final sort = sorts.firstOrNull;
      cubit.setCurrencySort(sort?.key, sort?.ascending ?? true);
    },
    applyTable: (cubit, sort) =>
        cubit.setCurrencySort(sort.key, sort.ascending),
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<bool>(
      requestKey: (slot.cubit, q.search),
      selected: q.active,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: CashboxKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: true,
        ),
        StatItem(
          labelKey: CashboxKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: false,
        ),
      ],
      loadCounts: () => slot.cubit.currencyCounts(q),
      onSelected: (active) => slot.cubit.setQuery(
        q.copyWith(active: active, clearActive: q.active == active, page: 1),
      ),
    );
  },
  filterControls: (_) => const [],
  activeFilters: (_) => const [],
  createCubit: create,
  onAdd: (context) => _add(context, context.read<CashboxCurrenciesCubit>()),
  rowId: (row) => row.id,
  itemLabel: (row) => row.currency?.name ?? '',
  breadcrumb: (_) => FinanceBreadcrumb(
    section: CashboxKeys.cashboxes,
    parentName: cashbox.draft.name,
    onSectionTap: back,
  ),
  capabilities: CrudCapabilities(
    showAddAction: cashbox.active && canWrite,
    duplicate: false,
    bulkSelection: false,
    showRowActions: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  headerExtras: (slot) => [
    AppText.raw(cashbox.draft.name, type: AppTextType.titleMedium),
    if (!canWrite) const AppBadge(label: CashboxKeys.readOnly),
    if (!cashbox.active) const AppText(CashboxKeys.cashboxInactive),
  ],
  dataSection: (data) =>
      CrudDataSection<CashboxCurrency, CashboxQuery, CashboxCurrenciesCubit>(
        data: data,
        labels: const CrudLabels(edit: CashboxKeys.edit),
        icon: AppIcons.cash,
        emptyTitleKey: CashboxKeys.noCurrencies,
        emptyDescriptionKey: CashboxKeys.emptyDescription,
        noResultsTitleKey: CashboxKeys.noResults,
        noResultsDescriptionKey: CashboxKeys.emptyDescription,
        columns: [
          DataTableColumn<CashboxCurrency>(
            labelKey: CashboxKeys.currencyName,
            sortKey: 'name',
            priority: DataTableColumnPriority.primary,
            cellBuilder: (_, row) => cashboxText(row.currency?.name),
          ),
          DataTableColumn<CashboxCurrency>(
            labelKey: CashboxKeys.currencyCode,
            sortKey: 'currencyCode',
            cellBuilder: (_, row) => cashboxText(row.currency?.code),
          ),
          DataTableColumn<CashboxCurrency>(
            labelKey: CashboxKeys.status,
            cellBuilder: (_, row) => cashboxStatus(row.active),
          ),
        ],
        cardBuilder: (_, row) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cashboxText(row.currency?.name),
            cashboxText(row.currency?.code),
            cashboxStatus(row.active),
          ],
        ),
        extraRowActions: (context, row) => [
          if (data.cubit.access.canWriteBranch(cashbox.draft.branchId))
            AppRowAction(
              icon: row.active ? AppIcons.close : AppIcons.check,
              labelKey: row.active
                  ? CashboxKeys.deactivate
                  : CashboxKeys.activate,
              onPressed: data.busyIds.contains(row.id)
                  ? null
                  : () => _toggle(context, data.cubit, row),
            ),
        ],
      ),
);

Future<void> _add(BuildContext context, CashboxCurrenciesCubit cubit) async {
  if (!cubit.access.canWriteBranch(cubit.cashbox.draft.branchId) ||
      !cubit.cashbox.active)
    return;
  await showAppFormDialog<CashboxCurrency>(
    context,
    (_) => CashboxCurrencyEditor(cubit: cubit),
  );
}

Future<void> _toggle(
  BuildContext context,
  CashboxCurrenciesCubit cubit,
  CashboxCurrency row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active ? CashboxKeys.deactivate : CashboxKeys.activate,
    messageKey: CashboxKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(
      row,
    )).fold((failure) => failure.messageKey, (_) => null),
  );
}
