import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'payment_summary.dart';
import 'payment_vouchers_screen.dart';
import 'voucher_input.dart';

class PaymentLineCard extends StatefulWidget {
  const PaymentLineCard({
    super.key,
    required this.editor,
    required this.line,
    this.onRemove,
    this.onAccountChanged,
    this.onAmountChanged,
  });
  final PaymentEditorCubit editor;
  final PaymentEntry line;
  final VoidCallback? onRemove;
  final ValueChanged<FinancialAccountOption?>? onAccountChanged;
  final VoidCallback? onAmountChanged;

  @override
  State<PaymentLineCard> createState() => _PaymentLineCardState();
}

class _PaymentLineCardState extends State<PaymentLineCard> {
  bool _allRates = false;

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final line = widget.line;
    final account = line.account;
    final currency = account?.currencyId;
    final displayCurrency = AppMoneyDisplayPreferences.maybeOf(
      context,
    )?.preferences?.primary;
    final showRates =
        account != null && currency != editor.refs.base && !editor.refund;
    final preferred = showRates ? editor.plan.lineSide : null;
    final quote = showRates ? editor.quotes[(currency!, preferred!)] : null;
    Widget rate(String side, PaymentExchangeRate quote) => Wrap(
      spacing: context.ui.spacing.xs,
      children: [
        AppFxRateBadge(side: FxRateSide.values.byName(side.toLowerCase())),
        AppText.raw(
          '1 ${editor.refs.codes[editor.refs.base]} = ${quote.rate} ${editor.refs.codes[currency]}',
        ),
        if (quote.source.isNotEmpty) AppText.raw(quote.source),
      ],
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          FormFieldRow(
            children: [
              SearchableDropdown<PaymentMethod>(
                labelKey: K.method,
                options: PaymentMethod.values,
                value: line.method,
                optionLabel: (value) =>
                    K.values.byName(value.name).tr(context: context),
                onChanged: (value) {
                  if (value != null) {
                    line.method = value;
                    editor.change();
                  }
                },
              ),
              CoreEntityPickerField<int>(
                label: K.account.tr(context: context),
                selected: [if (account != null) account.id],
                errorText: editor.validateLines && account == null
                    ? K.required.tr(context: context)
                    : null,
                options: [
                  for (final option in editor.accounts)
                    AppEntityOption(
                      value: option.id,
                      label: option.name,
                      subtitle: editor.refs.codes[option.currencyId],
                    ),
                ],
                onChanged: (values) {
                  line.account = editor.accounts
                      .where((option) => option.id == values.firstOrNull)
                      .firstOrNull;
                  line.sources.clear();
                  final onChange = widget.onAccountChanged;
                  if (onChange == null) {
                    editor.amountChanged();
                  } else {
                    onChange(line.account);
                  }
                },
              ),
              if (account != null)
                VoucherInput(
                  K.amount,
                  line.text,
                  (text) {
                    line.text = text;
                    (widget.onAmountChanged ?? editor.amountChanged)();
                  },
                  code: editor.refs.codes[currency],
                  error:
                      (editor.validateLines || line.text.isNotEmpty) &&
                          !line.amount.isPositive
                      ? K.positiveAmount
                      : null,
                ),
            ],
          ),
          if (account != null &&
              line.amount.isPositive &&
              displayCurrency != null &&
              displayCurrency != currency)
            AppBatchedMoneyText(
              money: line.amount,
              currency: paymentCurrency(context, editor, line.amount),
            ),
          if (showRates) ...[
            if (quote != null)
              rate(preferred!, quote)
            else
              const AppText(K.fxRequired),
            if (_allRates)
              for (final side in ['BUY', 'BOOK', 'SELL'])
                if (side != preferred)
                  if (editor.quotes[(currency!, side)] case final other?)
                    rate(side, other),
            AppButton(
              _allRates ? K.hideOtherRates : K.showOtherRates,
              variant: AppButtonVariant.outlined,
              onPressed: () => setState(() => _allRates = !_allRates),
            ),
          ],
          if (widget.onRemove case final remove?)
            AppButton(
              K.remove,
              variant: AppButtonVariant.outlined,
              onPressed: remove,
            ),
        ],
      ),
    );
  }
}
