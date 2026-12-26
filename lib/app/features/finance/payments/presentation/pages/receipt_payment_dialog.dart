import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/voucher_input.dart';
import 'package:accounting_software/app/features/finance/payments/domain/receipt_payment.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';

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
  final c = PaymentEditorCubit(
    sl(),
    sl<PaymentLookups>(),
    branch,
    supplier: supplier,
    invoice: invoice,
  );
  bool now = false;
  final entry = c.lines.single..text = total.toPlainString();
  final token = 'PI-$invoice-${DateTime.now().microsecondsSinceEpoch}';
  try {
    return await showAppFormDialog<({PaymentTask? pay})>(
      context,
      (context) => BlocBuilder<PaymentEditorCubit, PaymentEditorState>(
        bloc: c,
        builder: (context, _) {
          final a = entry.account;
          final hasQuote =
              a == null ||
              a.currencyId == c.refs.base ||
              c.quotes.containsKey((a.currencyId, c.plan.lineSide));
          final accountReady = a != null && hasQuote && entry.amount.isPositive;
          return AppFormDialog(
            titleKey: title,
            saveLabelKey: post,
            requireDirtyToSave: false,
            errorKey: c.error,
            saveEnabled: !now || accountReady,
            onSave: () async {
              if (!now) {
                Navigator.of(context).pop((pay: null as PaymentTask?));
                return;
              }
              try {
                final doc = Doc(
                  id: invoice,
                  documentDate: c.date,
                  currencyId: total.currencyId,
                  remaining: total,
                  documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
                );
                entry.sources[invoice] = entry.text;
                final allocations = c.plan.distribute([entry], [doc]);
                final draft = PaymentVoucherDraft(
                  type: c.type,
                  context: PaymentVoucherContext.onPurchaseReceipt,
                  branchId: branch,
                  paymentDate: c.date,
                  partyId: c.party,
                  referenceNumber: token,
                  lines: [
                    PaymentVoucherLineDraft(
                      financialAccountId: a!.id,
                      currencyId: a.currencyId,
                      amount: entry.amount,
                      direction: PaymentLineDirection.outgoing,
                      lineType: PaymentLineType.payment,
                      method: entry.method,
                    ),
                  ],
                  allocations: allocations,
                )..validate();
                Navigator.of(
                  context,
                ).pop((pay: ReceiptPayment(c.repo, draft).call));
              } on ArgumentError {
                c.error = K.overAllocated;
                c.refresh();
              } catch (_) {
                c.error = K.fxRequired;
                c.refresh();
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(impact),
                SearchableDropdown<bool>(
                  labelKey: K.method,
                  options: const [false, true],
                  optionLabel: (v) =>
                      (v ? K.now : K.credit).tr(context: context),
                  value: now,
                  onChanged: (v) {
                    now = v == true;
                    if (now && !c.ready) {
                      c.prepareReceipt(total.currencyId);
                    } else {
                      c.refresh();
                    }
                  },
                ),
                if (now)
                  if (c.busy)
                    const LinearProgressIndicator()
                  else if (c.ready) ...[
                    paymentPicker(
                      context,
                      K.account,
                      {
                        for (final x in c.accounts)
                          x.id: '${x.name} · ${c.refs.codes[x.currencyId]}',
                      },
                      a?.id,
                      (id) {
                        entry.account = c.accounts
                            .where((x) => x.id == id)
                            .firstOrNull;
                        if (entry.account case final selected?) {
                          try {
                            final from = selected.currencyId;
                            final rate = c.plan.rate(from, total.currencyId);
                            entry.text = Money(
                              (total.amount / rate).toDecimal(
                                scaleOnInfinitePrecision: 24,
                              ),
                              from,
                            ).rounded(c.refs.rounding[from]!).toPlainString();
                          } catch (_) {
                            entry.text = '';
                          }
                        }
                        c.change();
                      },
                    ),
                    VoucherInput(
                      K.amount,
                      entry.text,
                      (s) {
                        entry.text = s;
                        c.change();
                      },
                      code: c.refs.codes[a?.currencyId ?? total.currencyId],
                    ),
                    if (a != null && a.currencyId != c.refs.base)
                      if (c.quotes[(a.currencyId, c.plan.lineSide)]
                          case final q?)
                        AppText.raw(
                          '1 ${c.refs.codes[c.refs.base]} = ${q.rate} ${c.refs.codes[a.currencyId]} · ${q.source}',
                        )
                      else
                        const AppText(K.fxRequired),
                    if (!accountReady && hasQuote)
                      AppText(a == null ? K.required : K.positiveAmount),
                  ] else
                    AppButton(
                      K.now,
                      onPressed: () => c.prepareReceipt(total.currencyId),
                    ),
              ],
            ),
          );
        },
      ),
    );
  } finally {
    if (!c.isClosed) await c.close();
  }
}
