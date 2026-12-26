part of 'deferred_expense_list_config.dart';

Widget _data(
  CrudDataContext<
    DeferredExpense,
    DeferredExpenseQuery,
    DeferredExpenseListCubit
  >
  data,
) {
  final cubit = data.cubit;
  Widget amount(Money money) {
    final currency = cubit.batch?.currencies[money.currencyId];
    return currency == null
        ? const ValueOrDash(value: null)
        : AppBatchedMoneyText.resolved(money: money, currency: currency);
  }

  final columns = <(_K, String?, bool, Widget Function(DeferredExpense))>[
    (_K.document, 'document', false, (row) => AppText.raw('#${row.id}')),
    (_K.notes, null, false, (row) => AppText.raw(row.name)),
    (_K.category, null, false, (row) => ValueOrDash(value: row.category)),
    (
      _K.date,
      'date',
      false,
      (row) => AppDateText(value: row.date, dateOnly: true),
    ),
    (_K.amount, null, true, (row) => amount(row.amount)),
    (_K.remaining, null, true, (row) => amount(row.remaining)),
    (
      _K.status,
      'status',
      false,
      (row) => row.remaining.isPositive
          ? const AppBadge(label: _K.outstanding, tone: AppBadgeTone.warning)
          : const AppBadge(label: _K.settled, tone: AppBadgeTone.success),
    ),
  ];

  return AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: const [],
    child:
        CrudDataSection<
          DeferredExpense,
          DeferredExpenseQuery,
          DeferredExpenseListCubit
        >(
          data: data,
          columns: [
            for (final (label, sort, numeric, cell) in columns)
              DataTableColumn(
                labelKey: label,
                sortKey: sort,
                numeric: numeric,
                priority: label == _K.document
                    ? DataTableColumnPriority.primary
                    : DataTableColumnPriority.secondary,
                cellBuilder: (_, row) => cell(row),
              ),
          ],
          labels: const CrudLabels(edit: _K.settle),
          icon: AppIcons.payment,
          emptyTitleKey: _K.noRecords,
          emptyDescriptionKey: _K.description,
          noResultsTitleKey: _K.noRecords,
          noResultsDescriptionKey: _K.search,
          cardBuilder: (_, row) => AppDetailFields(
            fields: [
              for (final (label, _, _, cell) in columns)
                AppDetailField(label, cell(row)),
            ],
          ),
          extraRowActions: (context, row) {
            final access = context.watch<AccessCubit>();
            return [
              if (row.remaining.isPositive &&
                  access.canOperate(DeferredExpensePage.accrue) &&
                  access.can(DeferredExpensePage.pay))
                AppRowAction(
                  labelKey: _K.settle,
                  icon: AppIcons.payment,
                  onPressed: () => _edit(context, cubit, expense: row),
                ),
            ];
          },
        ),
  );
}

Future<void> _edit(
  BuildContext context,
  DeferredExpenseListCubit list, {
  DeferredExpense? expense,
}) async {
  final access = context.read<AccessCubit>();
  final batch = list.batch;
  if (batch == null ||
      access.state.selectedBranchId != list.branch ||
      !access.canOperate(DeferredExpensePage.accrue) ||
      (expense != null &&
          (!expense.remaining.isPositive ||
              !access.can(DeferredExpensePage.pay))))
    return;
  final editor = DeferredExpenseEditorCubit(list.remote, list.branch);
  try {
    final posted = await showTransactionDialog<bool>(
      context,
      (_) => DeferredExpenseForm(
        batch: batch,
        cubit: editor,
        access: access,
        expense: expense,
      ),
    );
    if (posted == true && context.mounted && !list.isClosed) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: _K.posted,
        type: MessageType.success,
      );
      await list.refresh();
    }
  } finally {
    await editor.close();
  }
}
