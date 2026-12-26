import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/allocation_table/allocation_table.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/voucher_input.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class PaymentEditorLines extends StatelessWidget {
  const PaymentEditorLines(this.c, {super.key});
  final PaymentEditorCubit c;
  @override
  Widget build(BuildContext context) {
    final refs = c.refs;
    final issue = c.invalidAllocation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        if (c.refund)
          SearchableDropdown<bool>(
            options: const [false, true],
            value: c.customerRefund,
            labelKey: K.type,
            optionLabel: (v) =>
                (v ? K.customerRefund : K.supplierRefund).tr(context: context),
            onChanged: (v) {
              if (v != null) {
                c.customerRefund = v;
                c.select(partyId: c.party);
              }
            },
          ),
        FormSection(
          title: K.method,
          children: [
            for (final l in c.lines) ...[
              FormFieldRow(
                key: ObjectKey(l),
                children: [
                  SearchableDropdown<PaymentMethod>(
                    labelKey: K.method,
                    options: PaymentMethod.values,
                    value: l.method,
                    optionLabel: (v) =>
                        K.values.byName(v.name).tr(context: context),
                    onChanged: (v) {
                      if (v != null) {
                        l.method = v;
                        c.change();
                      }
                    },
                  ),
                  paymentPicker(
                    context,
                    K.account,
                    {
                      for (final a in c.accounts)
                        a.id: '${a.name} · ${refs.codes[a.currencyId]}',
                    },
                    l.account?.id,
                    (id) {
                      l.account = c.accounts
                          .where((a) => a.id == id)
                          .firstOrNull;
                      l.sources.clear();
                      c.amountChanged();
                    },
                    error: c.validateLines && l.account == null
                        ? K.required
                        : null,
                  ),
                ],
              ),
              if (l.account != null || c.lines.length > 1)
                FormFieldRow(
                  children: [
                    if (l.account case final a?) ...[
                      SizedBox(
                        width: AppFieldWidth.small.of(context),
                        child: VoucherInput(
                          K.amount,
                          l.text,
                          (s) {
                            l.text = s;
                            c.amountChanged();
                          },
                          code: refs.codes[a.currencyId],
                          error:
                              (c.validateLines || l.text.isNotEmpty) &&
                                  !l.amount.isPositive
                              ? K.positiveAmount
                              : null,
                        ),
                      ),

                      if (a.currencyId != refs.base && !c.refund)
                        Column(
                          children: [
                            for (final side in ['BUY', 'BOOK', 'SELL'])
                              if (c.quotes[(a.currencyId, side)] case final q?)
                                Wrap(
                                  spacing: context.ui.spacing.xs,
                                  children: [
                                    AppFxRateBadge(
                                      side: FxRateSide.values.byName(
                                        side.toLowerCase(),
                                      ),
                                    ),
                                    AppText.raw(
                                      '${side == c.plan.lineSide ? '✓ ' : ''}1 ${refs.codes[refs.base]} = ${q.rate} ${refs.codes[a.currencyId]} · ${q.source}',
                                    ),
                                  ],
                                ),
                            if (!c.quotes.containsKey((
                              a.currencyId,
                              c.plan.lineSide,
                            )))
                              const AppText(K.fxRequired),
                          ],
                        ),
                    ],
                    if (c.lines.length > 1)
                      AppButton(
                        K.remove,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          c.lines.remove(l);
                          c.amountChanged();
                        },
                      ),
                  ],
                ),
            ],
            AppButton(
              K.addLine,
              variant: AppButtonVariant.outlined,
              onPressed: () {
                c.lines.add(PaymentEntry());
                c.change();
              },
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
                  remainingValue: AppText.raw(
                    '${d.remaining.toPlainString()} ${refs.codes[d.currencyId]}',
                  ),
                  allocationEditor: SizedBox(
                    width: AppFieldWidth.medium.of(context),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final l in c.lines)
                          if (l.account case final a?)
                            if (!c.refund || a.currencyId == d.currencyId) ...[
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
                                _equivalent(l, d),
                            ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _equivalent(PaymentEntry l, Doc d) {
    try {
      final source = l.account!.currencyId;
      final amount = Money.fromRaw(l.sources[d.id] ?? '0', source);
      final settled = amount
          .convert(
            rate: c.plan.rate(source, d.currencyId),
            toCurrencyId: d.currencyId,
          )
          .rounded(c.refs.rounding[d.currencyId]!);
      return AppText.raw(
        '${settled.toPlainString()} ${c.refs.codes[d.currencyId]}',
      );
    } catch (_) {
      return const AppText(K.fxRequired);
    }
  }
}
