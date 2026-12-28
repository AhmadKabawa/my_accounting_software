import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/allocation_table/allocation_table.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/voucher_input.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'payment_line_card.dart';
import 'payment_summary.dart';

class PaymentEditorLines extends StatelessWidget {
  const PaymentEditorLines(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) {
    final refs = c.refs;
    final issue = c.invalidAllocation;
    return AppMoneyDisplayBatch(
      kind: AppMoneyBatchKind.book,
      amounts: [
        for (final doc in c.docs) doc.remaining,
        for (final line in c.lines)
          if (line.account != null && line.amount.isPositive) line.amount,
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          FormSection(
            title: K.method,
            children: [
              for (final line in c.lines)
                PaymentLineCard(
                  key: ObjectKey(line),
                  editor: c,
                  line: line,
                  onRemove: c.lines.length == 1
                      ? null
                      : () => c.removeLine(line),
                ),
              if (!c.targetedRefund)
                AppButton(
                  K.addLine,
                  variant: AppButtonVariant.outlined,
                  onPressed: c.addLine,
                ),
            ],
          ),
          const AppText(K.openDocuments),
          AppButtonGroup(
            buttons: [
              AppButton(
                K.auto,
                variant: AppButtonVariant.outlined,
                onPressed: c.auto,
              ),
              AppButton(
                K.clear,
                variant: AppButtonVariant.outlined,
                onPressed: () {
                  c.manual = true;
                  for (final l in c.lines) {
                    l.sources.clear();
                  }
                  c.change();
                },
              ),
            ],
          ),
          if (c.docs.isEmpty)
            const AppText(K.empty)
          else
            AllocationTable(
              sourceHeader: K.reference,
              dateHeader: K.due,
              remainingHeader: K.remaining,
              allocationHeader: K.settled,
              rows: [
                for (final d in c.docs)
                  AllocationTableRow(
                    id: d.id.toString(),
                    date: d.dueDate ?? d.documentDate,
                    overdue: d.daysOverdue > 0,
                    sourceLabel: d.documentNumber ?? '',
                    remainingValue: AppBatchedMoneyText(
                      money: d.remaining,
                      currency: paymentCurrency(context, c, d.remaining),
                      keepNative: true,
                    ),
                    allocationEditor: SizedBox(
                      width: AppFieldWidth.medium.of(context),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final l in c.lines)
                            if (l.account case final a?)
                              if (!c.refund ||
                                  a.currencyId == d.currencyId) ...[
                                AppText.raw(a.name),
                                if (c.refund &&
                                    d.currencyId != refs.base &&
                                    c.originals[d.id] != null)
                                  AppText.raw(
                                    '1 ${refs.codes[d.currencyId]} = ${c.originals[d.id]} ${refs.codes[refs.base]}',
                                  ),
                                VoucherInput(
                                  K.sourceAmount,
                                  l.sources[d.id] ?? '',
                                  (s) {
                                    c.manual = true;
                                    l.sources[d.id] = s;
                                    c.change();
                                  },
                                  code: refs.codes[a.currencyId],
                                  error:
                                      issue != null &&
                                          issue.line == l &&
                                          issue.documentId == d.id
                                      ? (issue.invalidInput
                                            ? K.positiveAmount
                                            : K.overAllocated)
                                      : null,
                                ),
                                if (a.currencyId != d.currencyId)
                                  _equivalent(context, l, d),
                              ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _equivalent(BuildContext context, PaymentEntry line, Doc doc) {
    final settled = c.allocationEquivalent(line, doc);
    return settled == null
        ? const AppText(K.fxRequired)
        : AppBatchedMoneyText.resolved(
            money: settled,
            currency: paymentCurrency(context, c, settled),
          );
  }
}
