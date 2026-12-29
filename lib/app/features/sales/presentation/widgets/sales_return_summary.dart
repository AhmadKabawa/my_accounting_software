import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'sales_return_customer_picker.dart';
import 'sales_values.dart';

class SalesReturnSummary extends StatelessWidget {
  const SalesReturnSummary({
    super.key,
    required this.cubit,
    required this.state,
    required this.onSubmit,
  });
  final SalesReturnCubit cubit;
  final SalesReturnState state;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final invoice = cubit.context.invoice;
    final pieces = state.items.values.fold(
      Decimal.zero,
      (sum, item) => sum + item.quantity,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.xs,
        children: [
          if (invoice.customerId != null)
            Wrap(
              spacing: context.ui.spacing.sm,
              children: [
                const AppText(SalesKeys.customer),
                ValueOrDash(value: invoice.customer),
              ],
            )
          else if (cubit.canAssignCustomer)
            SalesReturnCustomerPicker(
              cubit: cubit,
              selected: state.customer,
              enabled: !state.locked,
            ),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              const AppText(SalesKeys.pieces),
              AppText.raw(pieces.toString(), type: AppTextType.docCode),
              const AppText(SalesKeys.estimatedRefund),
              saleAmount(invoice, value: cubit.estimate),
            ],
          ),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              const AppText(SalesKeys.cashLimit),
              saleAmount(invoice, value: cubit.context.cashLimit),
            ],
          ),
          AppButtonGroup(
            buttons: [
              for (final method in RefundMethod.values)
                AppButton(
                  refundLabel(method),
                  variant: state.method == method
                      ? AppButtonVariant.primary
                      : AppButtonVariant.outlined,
                  size: AppButtonSize.large,
                  onPressed: state.locked || cubit.blocked(method) != null
                      ? null
                      : () => cubit.choose(method),
                ),
            ],
          ),
          if (cubit.blocked(RefundMethod.cash) case final reason?)
            AppText(reason, type: AppTextType.bodySmall),
          if (cubit.blocked(RefundMethod.credit) case final reason?)
            AppText(reason, type: AppTextType.bodySmall),
          if (state.items.isNotEmpty)
            if (cubit.validation case final reason?)
              AppText(reason, type: AppTextType.bodySmall),
          AppButton(
            state.retryRequired ? CommonKeys.retry : SalesKeys.postReturn,
            isLoading: state.submitting,
            onPressed: cubit.canSubmit ? onSubmit : null,
          ),
        ],
      ),
    );
  }
}
