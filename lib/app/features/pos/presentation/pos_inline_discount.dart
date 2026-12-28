import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import 'pos_controller.dart';
import 'pos_discount.dart';
import 'pos_widgets.dart';

class PosInlineDiscount extends StatefulWidget {
  const PosInlineDiscount({super.key, required this.controller, this.index});
  final PosController controller;
  final int? index;
  @override
  State<PosInlineDiscount> createState() => _PosInlineDiscountState();
}

class _PosInlineDiscountState extends State<PosInlineDiscount> {
  PosController get c => widget.controller;
  int? get index => widget.index;
  late final basket = c.basket!;
  late final input = TextEditingController(
    text: index == null
        ? basket.discount
        : basket.lines[index!].discount.toString(),
  );
  DiscountEntry mode = DiscountEntry.amount;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!identical(c.basket, basket) || !c.editable) return;
    final amount = c.proposedDiscount(input.text, mode, index);
    if (amount != null) Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    final gap = context.ui.spacing.sm;
    final amount = c.proposedDiscount(input.text, mode, index);
    final labels = <DiscountEntry, AppKey>{
      DiscountEntry.amount: PosKeys.discountAmount,
      DiscountEntry.percent: PosKeys.percentage,
      DiscountEntry.net: PosCounterKeys.net,
    };
    return AlertDialog(
      insetPadding: context.ui.padding.all(AppSpacing.sm),
      title: AppText(
        index == null ? PosCounterKeys.invoice : PosKeys.lineDiscount,
      ),
      content: SizedBox(
        width: AppComponentSize.detailsPanelWidth.of(context),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (index != null)
                if (basket.lines[index!].variant.title case final String name)
                  AppText.raw(name, type: AppTextType.titleSmall),
              if (index != null)
                PosSummaryRow(
                  label: PosCounterKeys.price,
                  value: posMoney(c, basket.lines[index!].variant.price!),
                ),
              PosSummaryRow(
                label: PosCounterKeys.subtotal,
                value: posMoney(
                  c,
                  Money(c.discountBase(index), basket.currency),
                ),
              ),
              if (index == null &&
                  mode == DiscountEntry.percent &&
                  c.gross() != c.discountBase(null))
                PosSummaryRow(
                  label: PosCounterKeys.percentBase,
                  value: posMoney(c, Money(c.gross(), basket.currency)),
                ),
              PosSummaryRow(
                label: PosKeys.discountCap,
                muted: true,
                value: posMoney(
                  c,
                  Money(c.discountAllowance(index: index), basket.currency),
                ),
              ),
              SizedBox(height: gap),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final entry in labels.entries)
                    AppButton(
                      entry.value,
                      size: AppButtonSize.small,
                      variant: entry.key == mode
                          ? AppButtonVariant.secondary
                          : AppButtonVariant.outlined,
                      onPressed: () => setState(() {
                        mode = entry.key;
                        input.clear();
                      }),
                    ),
                ],
              ),
              SizedBox(height: gap),
              AppMoneyInput.amount(
                controller: input,
                amountLabel: labels[mode]!,
                onAmountChanged: (_) => setState(() {}),
                onSubmitted: _confirm,
              ),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final n in [0, 5, 10, 15])
                    AppButton.raw(
                      '$n%',
                      variant: AppButtonVariant.text,
                      onPressed:
                          c.proposedDiscount(
                                '$n',
                                DiscountEntry.percent,
                                index,
                              ) ==
                              null
                          ? null
                          : () => setState(() {
                              mode = DiscountEntry.percent;
                              input.text = '$n';
                            }),
                    ),
                ],
              ),
              if (amount == null && input.text.isNotEmpty)
                AppText(
                  PosKeys.invalidAmount,
                  color: Theme.of(context).colorScheme.error,
                ),
              if (amount != null)
                PosSummaryRow(
                  label: PosCounterKeys.net,
                  value: posMoney(
                    c,
                    Money(c.discountBase(index) - amount, basket.currency),
                    approx: true,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          PosKeys.cancel,
          onPressed: () => Navigator.pop(context),
          variant: AppButtonVariant.outlined,
        ),
        AppButton(PosKeys.confirm, onPressed: amount == null ? null : _confirm),
      ],
    );
  }
}
