import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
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

typedef _Slot = CrudSlotContext<Expense, ExpenseQuery, ExpensesCubit>;

CrudListConfig<Expense, ExpenseQuery, ExpensesCubit, PagedMutationKind>
expensesListConfig(
  ExpensesCubit Function() createCubit,
  ExpenseLookups lookups,
) => CrudListConfig(
  screenId: 'finance.expenses',
  titleKey: ExpenseKeys.title,
  manageAccess: ExpenseAccess.manage,
  searchHintKey: ExpenseKeys.reference,
  addLabelKey: ExpenseKeys.add,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.reference ?? row.category,
  capabilities: const CrudCapabilities(
    showSearch: false,
    showStats: false,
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
  onAdd: (context) => _edit(context, context.read<ExpensesCubit>(), lookups),
  breadcrumb: (_) => const FinanceBreadcrumb(section: ExpenseKeys.title),
  sort: CrudSortConfig(
    options: const [FilterBarSortOption(key: 'date', label: ExpenseKeys.date)],
    maxSorts: 1,
    current: (query) => [FilterBarSort('date', query.ascending)],
    tableKey: (_) => 'date',
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        ascending: sorts.firstOrNull?.ascending ?? false,
      ),
    ),
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(page: 1, ascending: sort.ascending),
    ),
  ),
  filterControls: (slot) => _filters(slot, lookups),
  activeFilters: (slot) => _chips(slot, lookups),
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  dataSection: (data) => CrudDataSection<Expense, ExpenseQuery, ExpensesCubit>(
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
        labelKey: ExpenseKeys.category,
        cellBuilder: (_, row) => expenseText(row.category),
      ),
      DataTableColumn(
        labelKey: ExpenseKeys.payee,
        cellBuilder: (_, row) => expenseText(row.payee),
      ),
      DataTableColumn(
        labelKey: ExpenseKeys.amount,
        numeric: true,
        cellBuilder: (_, row) => expenseAmount(row),
      ),
      DataTableColumn(
        labelKey: ExpenseKeys.account,
        cellBuilder: (_, row) => expenseText(row.account),
      ),
      DataTableColumn(
        labelKey: ExpenseKeys.status,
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
          onPressed: () => _edit(context, data.cubit, lookups, row),
        ),
    ],
  ),
);

Future<void> _edit(
  BuildContext context,
  ExpensesCubit cubit,
  ExpenseLookups lookups, [
  Expense? row,
]) async {
  final changed = await showExpenseEditor(
    context,
    access: cubit.access,
    branch: cubit.branch,
    lookups: lookups,
    repository: cubit.repository,
    original: row,
  );
  if (changed && !cubit.isClosed) await cubit.refresh();
}

Widget expenseText(String? value) => (value == null || value.isEmpty)
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget expenseAmount(Expense row) =>
    AppMoneyText(money: row.money, currency: row.currency.display);
Widget expenseStatus(Expense row) => AppBadge(
  label: ExpenseKeys.statusKey(row.status),
  tone: row.posted
      ? AppBadgeTone.success
      : row.draft
      ? AppBadgeTone.warning
      : AppBadgeTone.neutral,
);

List<Widget> _filters(_Slot slot, ExpenseLookups lookups) {
  final q = slot.state.query;
  return [
    AppDatePickerField(
      label: ExpenseKeys.date,
      value: q.date,
      clearable: true,
      onChanged: (value) => slot.cubit.setQuery(
        q.copyWith(page: 1, date: value, clearDate: value == null),
      ),
    ),
    _optionFilter(
      slot,
      ExpenseKeys.category,
      lookups.categories,
      q.categoryId,
      (id) => slot.cubit.setQuery(
        q.copyWith(page: 1, categoryId: id, clearCategory: id == null),
      ),
    ),
    _optionFilter(
      slot,
      ExpenseKeys.account,
      lookups.accounts,
      q.accountId,
      (id) => slot.cubit.setQuery(
        q.copyWith(page: 1, accountId: id, clearAccount: id == null),
      ),
    ),
    CoreEntityPickerField<String>(
      label: ExpenseKeys.status.tr(context: slot.context),
      selected: q.status == null ? const [] : [q.status!],
      options: [
        for (final status in ['DRAFT', 'POSTED', 'REVERSED'])
          AppEntityOption(
            value: status,
            label: ExpenseKeys.statusKey(status).tr(context: slot.context),
          ),
      ],
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          status: values.firstOrNull,
          clearStatus: values.isEmpty,
        ),
      ),
    ),
  ];
}

Widget _optionFilter(
  _Slot slot,
  ExpenseKeys key,
  List<ExpenseOption> options,
  int? id,
  ValueChanged<int?> onChanged,
) => CoreEntityPickerField<int>(
  label: key.tr(context: slot.context),
  selected: id == null ? const [] : [id],
  options: [
    for (final option in options)
      AppEntityOption(value: option.id, label: option.name),
  ],
  onChanged: (values) => onChanged(values.firstOrNull),
);

List<FilterBarFilter> _chips(_Slot slot, ExpenseLookups lookups) {
  final q = slot.state.query;
  String label(List<ExpenseOption> options, int? id) =>
      options.where((o) => o.id == id).firstOrNull?.name ??
      CommonKeys.noValue.tr(context: slot.context);
  return [
    if (q.categoryId != null)
      FilterBarFilter(
        id: 'category',
        label: ExpenseKeys.category,
        value: label(lookups.categories, q.categoryId),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearCategory: true)),
      ),
    if (q.accountId != null)
      FilterBarFilter(
        id: 'account',
        label: ExpenseKeys.account,
        value: label(lookups.accounts, q.accountId),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearAccount: true)),
      ),
    if (q.status != null)
      FilterBarFilter(
        id: 'status',
        label: ExpenseKeys.status,
        value: ExpenseKeys.statusKey(q.status!).tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearStatus: true)),
      ),
    if (q.date != null)
      FilterBarFilter(
        id: 'date',
        label: ExpenseKeys.date,
        value: MaterialLocalizations.of(
          slot.context,
        ).formatCompactDate(q.date!),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearDate: true)),
      ),
  ];
}
