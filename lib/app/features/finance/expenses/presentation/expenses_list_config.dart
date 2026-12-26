import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_editor.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

part 'sections/expense_filters.dart';
part 'sections/expense_create_actions.dart';

typedef _Slot = CrudSlotContext<Expense, ExpenseQuery, ExpensesCubit>;

CrudListConfig<Expense, ExpenseQuery, ExpensesCubit, PagedMutationKind>
expensesListConfig(
  ExpensesCubit Function() createCubit,
  ExpenseLookups lookups,
  ExpenseReceipts receipts, {
  List<ExpenseOption> quickCategories = const [],
}) => CrudListConfig(
  screenId: 'finance.expenses',
  titleKey: ExpenseKeys.title,
  manageAccess: ExpenseAccess.manage,
  searchHintKey: ExpenseKeys.searchDocuments,
  addLabelKey: ExpenseKeys.add,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.reference ?? row.category,
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  addEnabled: (slot) =>
      slot.cubit.canWrite &&
      lookups.accounts.any((a) => a.active) &&
      lookups.categories.any((a) => a.active),
  headerExtras: (slot) => [
    if (!slot.cubit.canWrite)
      const AppText(ExpenseKeys.readOnly)
    else if (!lookups.accounts.any((a) => a.active))
      const AppText(ExpenseKeys.noAccounts)
    else if (!lookups.categories.any((a) => a.active))
      const AppText(ExpenseKeys.noCategories),
  ],
  addMenuEntries: (slot) =>
      _createEntries(slot, lookups, receipts, quickCategories),
  onAdd: (context) =>
      _edit(context, context.read<ExpensesCubit>(), lookups, receipts),
  breadcrumb: (_) => const FinanceBreadcrumb(section: ExpenseKeys.title),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: ExpenseKeys.date),
      FilterBarSortOption(key: 'reference', label: ExpenseKeys.reference),
      FilterBarSortOption(key: 'amount', label: ExpenseKeys.amountByCurrency),
      FilterBarSortOption(key: 'status', label: ExpenseKeys.status),
    ],
    maxSorts: 1,
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        ascending: sorts.firstOrNull?.ascending ?? false,
        sort: _expenseSort(sorts.firstOrNull?.key),
      ),
    ),
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        ascending: sort.ascending,
        sort: _expenseSort(sort.key),
      ),
    ),
  ),
  statsBuilder: _expenseCounts,
  filterControls: (slot) => _filters(slot, lookups),
  activeFilters: (slot) => _chips(slot, lookups),
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  dataSection: (data) => AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [
      for (final row in data.rows)
        if (row.draft) row.money,
    ],
    child: CrudDataSection<Expense, ExpenseQuery, ExpensesCubit>(
      data: data,
      labels: const CrudLabels(edit: ExpenseKeys.detail),
      icon: AppIcons.payment,
      emptyTitleKey: ExpenseKeys.empty,
      emptyDescriptionKey: ExpenseKeys.emptyDescription,
      noResultsTitleKey: ExpenseKeys.noResults,
      noResultsDescriptionKey: ExpenseKeys.clearFilters,
      columns: [
        DataTableColumn(
          labelKey: ExpenseKeys.date,
          sortKey: 'date',
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) => AppDateText(value: row.date, dateOnly: true),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.reference,
          sortKey: 'reference',
          cellBuilder: (_, row) => expenseText(row.reference),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.category,
          cellBuilder: (_, row) => expenseText(row.category),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.payee,
          cellBuilder: (_, row) => expenseText(row.payee),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.amount,
          sortKey: 'amount',
          numeric: true,
          cellBuilder: (_, row) => expenseAmount(row),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.account,
          cellBuilder: (_, row) => expenseText(row.account),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.status,
          sortKey: 'status',
          cellBuilder: (_, row) => expenseStatus(row),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.receipt,
          cellBuilder: (_, row) => AppText(
            row.receipt == null
                ? ExpenseKeys.receiptAbsent
                : ExpenseKeys.receiptPresent,
          ),
        ),
      ],
      cardBuilder: (_, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          expenseText(row.category),
          expenseAmount(row),
          expenseStatus(row),
          AppDateText(value: row.date, dateOnly: true),
          expenseText(row.account),
          expenseText(row.payee),
          AppText(
            row.receipt == null
                ? ExpenseKeys.receiptAbsent
                : ExpenseKeys.receiptPresent,
          ),
        ],
      ),
      onRowTap: (row) async {
        final context = data.context;
        if (context == null) return;
        await context.push('/finance/expenses/${row.id}');
        if (!data.cubit.isClosed) await data.cubit.refresh();
      },
      extraRowActions: (context, row) => [
        if (data.cubit.canWrite && row.draft)
          AppRowAction(
            icon: AppIcons.edit,
            labelKey: ExpenseKeys.saveDraft,
            onPressed: () =>
                _edit(context, data.cubit, lookups, receipts, row: row),
          ),
      ],
    ),
  ),
);

ExpenseSort _expenseSort(String? key) => switch (key) {
  'reference' => ExpenseSort.reference,
  'amount' => ExpenseSort.amount,
  'status' => ExpenseSort.status,
  _ => ExpenseSort.date,
};

Widget expenseText(String? value) => (value == null || value.isEmpty)
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget expenseAmount(Expense row) => row.draft
    ? AppBatchedMoneyText(money: row.money, currency: row.currency.display)
    : AppBatchedMoneyText.resolved(
        money: row.money,
        currency: row.currency.display,
      );
Widget expenseStatus(Expense row) => AppBadge(
  label: ExpenseKeys.statusKey(row.status),
  tone: row.posted
      ? AppBadgeTone.success
      : row.draft
      ? AppBadgeTone.warning
      : AppBadgeTone.neutral,
);
