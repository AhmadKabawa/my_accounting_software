import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/voucher_input.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class PaymentSummaryValues extends StatelessWidget {
  const PaymentSummaryValues(this.c, {super.key});
  final PaymentEditorCubit c;

  @override
  Widget build(BuildContext context) {
    final summary = c.summary;
    final problem = switch (summary.problem) {
      PaymentSummaryProblem.overAllocated => K.overAllocated,
      PaymentSummaryProblem.fxRequired => K.fxRequired,
      PaymentSummaryProblem.unallocatedRefund => K.fullyAllocate,
      null => null,
    };
    if (problem != null) return AppText(problem);
    final fields = {
      K.before: summary.before,
      K.amount: summary.paid,
      K.settled: summary.applied,
      K.advance: summary.advance,
      K.after: summary.after,
    };
    return AppMoneyDisplayBatch(
      kind: AppMoneyBatchKind.book,
      amounts: [for (final values in fields.values) ...values.values],
      child: StickySummaryBar(
        items: [
          for (final (label, values) in fields.entries.map(
            (e) => (e.key, e.value),
          ))
            StickySummaryItem(
              label: label,
              value: values.isEmpty
                  ? const AppText(K.unavailable)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final money in values.values)
                          AppBatchedMoneyText(
                            money: money,
                            currency: paymentCurrency(context, c, money),
                            keepNative: true,
                          ),
                      ],
                    ),
            ),
        ],
      ),
    );
  }
}

CurrencyDisplay paymentCurrency(
  BuildContext context,
  PaymentEditorCubit c,
  Money money,
) => CurrencyDisplay(
  currencyId: money.currencyId,
  label: c.refs.codes[money.currencyId] ?? K.unavailable.tr(context: context),
  decimalPlaces:
      c.refs.rounding[money.currencyId]?.decimalPlaces ??
      money.amount.scale.clamp(0, MoneyRounding.maxDecimalPlaces),
);

class PaymentAdvance extends StatelessWidget {
  const PaymentAdvance(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) {
    final documents = c.advanceDocuments;
    return AppMoneyDisplayBatch(
      kind: AppMoneyBatchKind.book,
      amounts: [for (final doc in documents) doc.remaining],
      child: Column(
        children: [
          for (final doc in documents) ...[
            ValueOrDash(value: doc.documentNumber),
            AppBatchedMoneyText(
              money: doc.remaining,
              currency: paymentCurrency(context, c, doc.remaining),
            ),
            VoucherInput(
              K.advance,
              c.advanceInputs[doc.id] ?? '',
              (s) {
                c.advanceInputs[doc.id] = s;
                c.refresh();
              },
              code: c.refs.codes[doc.currencyId],
            ),
            AppButton(
              K.apply,
              variant: AppButtonVariant.outlined,
              onPressed: () async {
                final advance = c.prepareAdvance(doc);
                if (advance != null &&
                    await showConfirmDialog(
                      context,
                      titleKey: K.apply,
                      messageKey: K.postConfirm,
                    )) {
                  await c.apply(advance);
                }
              },
            ),
          ],
        ],
      ),
    );
  }
}

class PaymentReversal extends StatelessWidget {
  const PaymentReversal(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) => FormFieldRow(
    children: [
      VoucherInput(
        K.reverseReason,
        c.reverseReason,
        (s) {
          c.reverseReason = s;
          c.error = null;
          c.refresh();
        },
        error: c.error == K.required ? K.required : null,
      ),
      AppButton(
        K.reverse,
        variant: AppButtonVariant.danger,
        onPressed: () async {
          if (c.reverseReason.trim().isEmpty) {
            c.error = K.required;
            c.refresh();
            return;
          }
          if (await showConfirmDialog(
            context,
            titleKey: K.reverse,
            messageKey: K.reverseReason,
            severity: ConfirmDialogSeverity.critical,
          ))
            await c.reverse();
        },
      ),
    ],
  );
}
