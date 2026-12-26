part of '../expenses_list_config.dart';

List<AppMenuEntry> _createEntries(
  _Slot slot,
  ExpenseLookups lookups,
  ExpenseReceipts receipts,
) {
  final cubit = slot.cubit;
  final context = slot.context;
  final categories =
      lookups.categories.where((option) => option.active).toList()
        ..sort((first, second) {
          final label = first.name.toLowerCase().compareTo(
            second.name.toLowerCase(),
          );
          return label == 0 ? first.id.compareTo(second.id) : label;
        });
  final canCreate =
      cubit.canWrite &&
      categories.isNotEmpty &&
      lookups.accounts.any((option) => option.active);
  return [
    AppMenuEntry(
      label: ExpenseKeys.generalExpense,
      description: ExpenseKeys.generalExpenseHint,
      icon: AppIcons.add,
      enabled: canCreate,
      onSelected: () => _edit(context, cubit, lookups, receipts),
    ),
    for (final category in categories)
      AppMenuEntry(
        label: ExpenseKeys.quickCategoryTitle,
        labelArgs: {'category': category.name},
        description: ExpenseKeys.quickCategoryHint,
        icon: AppIcons.attributes,
        enabled: canCreate,
        onSelected: () =>
            _edit(context, cubit, lookups, receipts, categoryId: category.id),
      ),
    if (cubit.access.can(PayrollPage.read))
      AppMenuEntry(
        label: ExpenseKeys.payrollShortcut,
        description: ExpenseKeys.payrollShortcutHint,
        icon: AppIcons.cash,
        onSelected: () => context.push(FinanceRoutes.payroll.path),
      ),
    if (FinanceRoutes.paymentBranch(cubit.access, branch: cubit.branch) != null)
      AppMenuEntry(
        label: ExpenseKeys.supplierPaymentShortcut,
        description: ExpenseKeys.supplierPaymentShortcutHint,
        icon: AppIcons.payment,
        onSelected: () => FinanceRoutes.launchPayment(
          context,
          branch: cubit.branch,
          customer: false,
        ),
      ),
  ];
}

Future<void> _edit(
  BuildContext context,
  ExpensesCubit cubit,
  ExpenseLookups lookups,
  ExpenseReceipts receipts, {
  Expense? row,
  int? categoryId,
}) async {
  final changed = await showExpenseEditor(
    context,
    access: cubit.access,
    branch: cubit.branch,
    lookups: lookups,
    receipts: receipts,
    categoryId: categoryId,
    repository: cubit.repository,
    original: row,
  );
  if (changed && !cubit.isClosed) await cubit.refresh();
}
