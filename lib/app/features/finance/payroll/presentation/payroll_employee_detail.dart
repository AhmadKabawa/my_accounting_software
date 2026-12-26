import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';

import 'payroll_cubit.dart';
import 'payroll_keys.dart';
import 'payroll_row_actions.dart';
import 'payroll_values.dart';

class PayrollEmployeeDetail extends StatelessWidget {
  const PayrollEmployeeDetail({
    super.key,
    required this.employeeId,
    required this.access,
  });
  final int employeeId;
  final AccessCubit access;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PayrollEditorCubit, PayrollState>(
        builder: (context, state) {
          final cubit = context.read<PayrollEditorCubit>();
          final data = state.data;
          final employee = data?.employees
              .where((row) => row.id == employeeId)
              .firstOrNull;
          final breadcrumb = AppBreadcrumb(
            items: [
              AppBreadcrumbItem(
                label: PayrollKeys.title,
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(
                      Uri(
                        path: FinanceRoutes.payroll.path,
                        queryParameters: {
                          if (state.month case final month?)
                            'month': DateOnly.toApiString(month),
                        },
                      ).toString(),
                    );
                  }
                },
              ),
              const AppBreadcrumbItem(label: PayrollKeys.details),
            ],
          );
          if (employee == null || data == null) {
            return DetailPageTemplate(
              titleKey: PayrollKeys.details,
              breadcrumb: breadcrumb,
              sections: const [],
              state: state.error != null
                  ? AppPageState.error
                  : data == null
                  ? AppPageState.loading
                  : AppPageState.empty,
              errorKey: state.error,
              onRetry: () => cubit.read(state.month, employee: employeeId),
            );
          }
          final terms = employee.terms;
          final accrual = employee.accrual;
          final advances = payrollAdvances(data, employee);
          return AppMoneyDisplayBatch(
            kind: AppMoneyBatchKind.book,
            amounts: [if (terms != null) terms.amount],
            child: DetailPageTemplate(
              titleKey: PayrollKeys.details,
              breadcrumb: breadcrumb,
              detailHeader: AppDetailHeader(
                titleKey: PayrollKeys.details,
                identity: AppText.raw(employee.name),
                amount: payrollMoney(data, accrual?.remaining),
                status: payrollStatus(employee),
                actions: [
                  for (final action in payrollRowActions(
                    context,
                    access: access,
                    remote: cubit.remote,
                    branch: cubit.branch,
                    employee: employee,
                    data: data,
                    reload: () => cubit.read(data.month, employee: employeeId),
                  ))
                    AppButton(
                      action.labelKey,
                      icon: action.icon,
                      onPressed: action.onPressed,
                    ),
                ],
              ),
              sections: [
                AppPageSection(
                  titleKey: PayrollKeys.terms,
                  children: [
                    if (terms == null)
                      const AppText(PayrollKeys.noTerms)
                    else
                      AppDetailFields(
                        fields: [
                          AppDetailField(
                            PayrollKeys.salary,
                            payrollMoney(data, terms.amount, posted: false),
                          ),
                          AppDetailField(
                            PayrollKeys.dueDay,
                            AppText.raw(
                              MaterialLocalizations.of(
                                context,
                              ).formatDecimal(terms.dueDay),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                AppPageSection(
                  titleKey: PayrollKeys.accrual,
                  children: [
                    if (accrual == null)
                      const AppText(PayrollKeys.noAccrual)
                    else
                      AppDetailFields(
                        fields: [
                          AppDetailField(
                            PayrollKeys.dueDate,
                            AppDateText(value: accrual.due, dateOnly: true),
                          ),
                          AppDetailField(
                            PayrollKeys.accrual,
                            payrollMoney(data, accrual.amount),
                          ),
                          AppDetailField(
                            PayrollKeys.paid,
                            payrollMoney(data, employee.paid),
                          ),
                          AppDetailField(
                            PayrollKeys.remaining,
                            payrollMoney(data, accrual.remaining),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
              sideSections: [
                if (advances.isNotEmpty)
                  AppPageSection(
                    titleKey: PayrollKeys.advanceBalance,
                    children: [
                      for (final advance in advances)
                        AppDetailFields(
                          fields: [
                            AppDetailField(
                              PayrollKeys.date,
                              AppDateText(value: advance.date, dateOnly: true),
                            ),
                            AppDetailField(
                              PayrollKeys.advanceBalance,
                              payrollMoney(data, advance.remaining),
                            ),
                          ],
                        ),
                    ],
                  ),
              ],
            ),
          );
        },
      );
}
