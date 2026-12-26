import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/voucher_input.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class PaymentSummary extends StatelessWidget {
  const PaymentSummary(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) {
    final paid = <int, Money>{},
        applied = <int, Money>{},
        advance = <int, Money>{},
        before = {for (final b in c.balances) b.currencyId: b.balance};
    void add(Map<int, Money> map, Money m) {
      map[m.currencyId] = (map[m.currencyId] ?? Money.zero(m.currencyId)) + m;
    }

    for (final l in c.lines) {
      if (l.account != null) add(paid, l.amount);
    }
    K? problem;
    try {
      for (final a in c.plan.distribute(c.lines, c.docs)) {
        add(
          a.kind == PaymentAllocationKind.advance ? advance : applied,
          a.settledAmount,
        );
      }
    } on ArgumentError {
      problem = K.overAllocated;
    } catch (_) {
      problem = K.fxRequired;
    }
    if (c.refund && advance.isNotEmpty) problem = K.fullyAllocate;
    final after = {...before};
    final out =
        c.type == PaymentVoucherType.supplierPayment ||
        c.refund && c.customerRefund;
    for (final m in [...applied.values, ...advance.values]) {
      if (before.containsKey(m.currencyId)) add(after, out ? m : -m);
    }
    StickySummaryItem item(K k, Map<int, Money> values) => StickySummaryItem(
      label: k,
      value: values.isEmpty
          ? const AppText(K.unavailable)
          : AppText.raw(
              values.values
                  .map(
                    (m) => '${m.toPlainString()} ${c.refs.codes[m.currencyId]}',
                  )
                  .join(' · '),
            ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (problem != null)
          AppText(problem)
        else
          StickySummaryBar(
            items: [
              item(K.before, before),
              item(K.amount, paid),
              item(K.settled, applied),
              item(K.advance, advance),
              item(K.after, after),
            ],
          ),
        AppButtonGroup(
          buttons: [
            AppButton(
              K.saveDraft,
              variant: AppButtonVariant.outlined,
              onPressed: problem == null ? () => c.save(false) : null,
            ),
            AppButton(
              K.post,
              onPressed: problem == null
                  ? () async {
                      if (await showConfirmDialog(
                        context,
                        titleKey: K.post,
                        messageKey: K.postConfirm,
                        severity: ConfirmDialogSeverity.warning,
                      ))
                        await c.save(true);
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class PaymentAdvance extends StatelessWidget {
  const PaymentAdvance(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) {
    final currencies = c.saved!.allocations
        .where((a) => a.kind == PaymentAllocationKind.advance)
        .map((a) => a.sourceCurrencyId)
        .toSet();
    return Column(
      children: [
        for (final d in c.docs)
          if (currencies.contains(d.currencyId)) ...[
            AppText.raw(
              '${d.documentNumber ?? ''} · ${d.remaining.toPlainString()} ${c.refs.codes[d.currencyId]}',
            ),
            VoucherInput(
              K.advance,
              c.advanceInputs[d.id] ?? '',
              (s) {
                c.advanceInputs[d.id] = s;
                c.refresh();
              },
              code: c.refs.codes[d.currencyId],
            ),
            AppButton(
              K.apply,
              variant: AppButtonVariant.outlined,
              onPressed: () async {
                final amount = Money(
                  Decimal.tryParse(c.advanceInputs[d.id] ?? '') ?? Decimal.zero,
                  d.currencyId,
                );
                if (!amount.isPositive || amount > d.remaining) {
                  c.error = K.overAllocated;
                  c.refresh();
                  return;
                }
                if (await showConfirmDialog(
                  context,
                  titleKey: K.apply,
                  messageKey: K.postConfirm,
                ))
                  await c.apply(
                    AdvanceApplicationDraft(
                      partyId: c.party!,
                      currencyId: d.currencyId,
                      allocations: [
                        AdvanceApplicationLineDraft(
                          documentId: d.id,
                          documentKind: d.documentKind,
                          amount: amount,
                        ),
                      ],
                    ),
                  );
              },
            ),
          ],
      ],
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
