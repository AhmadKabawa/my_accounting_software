import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/variant_choice_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/receipt_payment.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'payment_line_card.dart';
import 'payment_summary.dart';
import 'payment_vouchers_screen.dart';

typedef PaymentTask = Future<void> Function();

Future<({PaymentTask? pay})?> chooseReceiptPayment(
  BuildContext context, {
  required int branch,
  required int supplier,
  required int invoice,
  required Money total,
  required AppKey title,
  required AppKey impact,
  required AppKey post,
}) async {
  final editor = PaymentEditorCubit(
    sl(),
    sl<PaymentLookups>(),
    branch,
    supplier: supplier,
    invoice: invoice,
  );
  try {
    return await showTransactionDialog<({PaymentTask? pay})>(
      context,
      (_) => _ReceiptPaymentDialog(
        editor: editor,
        total: total,
        invoice: invoice,
        title: title,
        impact: impact,
        post: post,
      ),
    );
  } finally {
    await editor.close();
  }
}

class _ReceiptPaymentDialog extends StatefulWidget {
  const _ReceiptPaymentDialog({
    required this.editor,
    required this.total,
    required this.invoice,
    required this.title,
    required this.impact,
    required this.post,
  });

  final PaymentEditorCubit editor;
  final Money total;
  final int invoice;
  final AppKey title, impact, post;

  @override
  State<_ReceiptPaymentDialog> createState() => _ReceiptPaymentDialogState();
}

class _ReceiptPaymentDialogState extends State<_ReceiptPaymentDialog> {
  bool _payNow = false;
  late final _reference =
      'PI-${widget.invoice}-${DateTime.now().microsecondsSinceEpoch}';
  PaymentEditorCubit get _editor => widget.editor;

  ReceiptPaymentPlan get _plan => ReceiptPaymentPlan(
    _editor.plan,
    OpenPaymentDocument(
      id: widget.invoice,
      documentDate: _editor.date,
      currencyId: widget.total.currencyId,
      remaining: widget.total,
      documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
    ),
  );

  (PaymentVoucherDraft?, Money?, K?) _payment() {
    try {
      final plan = _plan;
      return (
        plan.prepare(
          _editor.lines,
          party: _editor.party,
          branch: _editor.branch,
          reference: _reference,
        ),
        plan.remaining(_editor.lines),
        null,
      );
    } on ArgumentError {
      return (null, null, K.overAllocated);
    } on StateError {
      return (null, null, K.fxRequired);
    } on TypeError {
      return (null, null, K.fxRequired);
    }
  }

  void _suggest(PaymentEntry line, int? currencyId) {
    if (currencyId == null) return;
    try {
      line.text = _plan.suggest(
        _editor.lines.where((other) => !identical(line, other)).toList(),
        currencyId,
      );
    } catch (_) {
      line.text = '';
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PaymentEditorCubit, PaymentEditorState>(
    bloc: _editor,
    builder: (context, _) {
      final ready = _payNow && _editor.ready && !_editor.busy;
      final (draft, remaining, failure) = ready
          ? _payment()
          : (null, null, null);
      return AppFormDialog(
        titleKey: widget.title,
        saveLabelKey: widget.post,
        requireDirtyToSave: false,
        dirty: _payNow && _editor.dirty,
        busy: _editor.busy,
        errorKey: failure ?? (_payNow ? _editor.error : null),
        saveEnabled: !_payNow || draft != null,
        onSave: () async {
          if (!_payNow) {
            Navigator.of(context).pop((pay: null as PaymentTask?));
          } else if (draft != null) {
            Navigator.of(
              context,
            ).pop((pay: ReceiptPayment(_editor.repo, draft).call));
          }
        },
        footerSummary: remaining == null
            ? null
            : AppMoneyDisplayBatch(
                kind: AppMoneyBatchKind.book,
                amounts: [remaining],
                child: Wrap(
                  spacing: context.ui.spacing.sm,
                  children: [
                    const AppText(K.remaining),
                    AppBatchedMoneyText(
                      money: remaining,
                      currency: paymentCurrency(context, _editor, remaining),
                      keepNative: true,
                    ),
                  ],
                ),
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            AppText(widget.impact),
            VariantChoiceField<bool>(
              selected: _payNow,
              options: [
                AppChipOption(
                  value: false,
                  label: K.credit.tr(context: context),
                ),
                AppChipOption(value: true, label: K.now.tr(context: context)),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _payNow = value);
                if (value && !_editor.ready) {
                  _editor.prepareReceipt(widget.total.currencyId);
                }
              },
            ),
            if (ready)
              AppMoneyDisplayBatch(
                kind: AppMoneyBatchKind.book,
                amounts: [
                  for (final line in _editor.lines)
                    if (line.account != null && line.amount.isPositive)
                      line.amount,
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: context.ui.spacing.sm,
                  children: [
                    for (final line in _editor.lines)
                      PaymentLineCard(
                        key: ObjectKey(line),
                        editor: _editor,
                        line: line,
                        onRemove: _editor.lines.length <= 1
                            ? null
                            : () {
                                _editor.lines.remove(line);
                                _editor.change();
                              },
                        onAccountChanged: (account) {
                          _suggest(line, account?.currencyId);
                          _editor.change();
                        },
                        onAmountChanged: _editor.change,
                      ),
                    AppButton(
                      K.addLine,
                      variant: AppButtonVariant.outlined,
                      onPressed: () {
                        final entry = PaymentEntry(
                          account:
                              _editor.lines.last.account ??
                              _editor.defaultCashAccount,
                        );
                        _suggest(entry, entry.account?.currencyId);
                        _editor.lines.add(entry);
                        _editor.change();
                      },
                    ),
                  ],
                ),
              )
            else if (_payNow && !_editor.busy)
              AppButton(
                K.now,
                onPressed: () =>
                    _editor.prepareReceipt(widget.total.currencyId),
              ),
          ],
        ),
      );
    },
  );
}
