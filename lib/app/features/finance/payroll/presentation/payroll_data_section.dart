part of 'payroll_list_config.dart';

Widget _data(
  CrudDataContext<PayrollEmployee, PayrollQuery, PayrollListCubit> data,
) {
  final cubit = data.cubit;
  final payroll = cubit.data;
  final columns =
      <(PayrollKeys, String?, bool, Widget Function(PayrollEmployee))>[
        (PayrollKeys.employee, 'name', false, (row) => AppText.raw(row.name)),
        (
          PayrollKeys.salary,
          null,
          true,
          (row) => payrollMoney(payroll, row.terms?.amount, posted: false),
        ),
        (
          PayrollKeys.accrual,
          null,
          true,
          (row) => payrollMoney(payroll, row.accrual?.amount),
        ),
        (
          PayrollKeys.paid,
          null,
          true,
          (row) => payrollMoney(payroll, row.paid),
        ),
        (
          PayrollKeys.remaining,
          null,
          true,
          (row) => payrollMoney(payroll, row.accrual?.remaining),
        ),
        (
          PayrollKeys.advanceBalance,
          null,
          true,
          (row) {
            final advances = payrollAdvances(payroll, row);
            return advances.isEmpty
                ? payrollMoney(payroll, null)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final advance in advances)
                        payrollMoney(payroll, advance.remaining),
                    ],
                  );
          },
        ),
        (PayrollKeys.status, 'status', false, payrollStatus),
      ];
  return AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [
      for (final row in data.rows)
        if (row.terms case final terms?) terms.amount,
    ],
    child: CrudDataSection<PayrollEmployee, PayrollQuery, PayrollListCubit>(
      data: data,
      columns: [
        for (final (label, sort, numeric, cell) in columns)
          DataTableColumn(
            labelKey: label,
            sortKey: sort,
            numeric: numeric,
            priority: label == PayrollKeys.employee
                ? DataTableColumnPriority.primary
                : DataTableColumnPriority.secondary,
            cellBuilder: (_, row) => cell(row),
          ),
      ],
      labels: const CrudLabels(edit: PayrollKeys.details),
      icon: AppIcons.person,
      emptyTitleKey: PayrollKeys.noEmployees,
      emptyDescriptionKey: PayrollKeys.description,
      noResultsTitleKey: PayrollKeys.noEmployees,
      noResultsDescriptionKey: PayrollKeys.search,
      cardBuilder: (_, row) => AppDetailFields(
        fields: [
          for (final (label, _, _, cell) in columns)
            AppDetailField(label, cell(row)),
        ],
      ),
      onRowTap: (row) async {
        final context = data.context;
        if (payroll == null || context == null || !cubit.canUseRows ||
            !identical(cubit.data, payroll)) return;
        final path = Uri(
          path: FinanceRoutes.payroll.path,
          queryParameters: {
            'employee': '${row.id}',
            'month': DateOnly.toApiString(payroll.month),
          },
        );
        await context.push(path.toString());
        if (!cubit.isClosed) await cubit.refresh();
      },
      extraRowActions: (context, row) => payrollRowActions(
        context,
        access: context.read<AccessCubit>(),
        remote: cubit.remote,
        branch: cubit.branch,
        employee: row,
        data: cubit.canUseRows ? payroll : null,
        reload: cubit.refresh,
      ),
    ),
  );
}
