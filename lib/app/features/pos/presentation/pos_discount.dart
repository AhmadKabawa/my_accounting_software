import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosDiscount extends StatefulWidget {
  const PosDiscount({super.key, required this.controller, this.index});
  final PosController controller;
  final int? index;
  @override
  State<PosDiscount> createState() => _PosDiscountState();
}

class _PosDiscountState extends State<PosDiscount> {
  PosController get c => widget.controller;
  late final value = TextEditingController(
    text: widget.index == null
        ? c.basket!.discount
        : c.basket!.lines[widget.index!].discount.toString(),
  );
  bool percent = false, invalid = false;
  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  void _confirm() {
    try {
      final n = posDecimal(posNumber(value.text));
      final amount = MoneyRounding(decimalPlaces: 4).apply(
        percent ? n * c.gross(index: widget.index) * Decimal.parse('0.01') : n,
      );
      if (n.sign < 0 ||
          amount > c.discountAllowance(index: widget.index) ||
          (percent && n > Decimal.fromInt(100))) {
        setState(() => invalid = true);
        return;
      }
      Navigator.pop(context, amount);
    } catch (_) {
      setState(() => invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const AppText(PosKeys.discount),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(PosKeys.discountCap),
        posMoney(
          c,
          Money(c.discountAllowance(index: widget.index), c.basket!.currency),
        ),
        Wrap(
          children: [
            AppButton(
              PosKeys.discountAmount,
              onPressed: () {
                setState(() {
                  percent = false;
                  value.clear();
                });
              },
              variant: percent
                  ? AppButtonVariant.outlined
                  : AppButtonVariant.primary,
            ),
            AppButton(
              PosKeys.percentage,
              onPressed: () {
                setState(() {
                  percent = true;
                  value.clear();
                });
              },
              variant: percent
                  ? AppButtonVariant.primary
                  : AppButtonVariant.outlined,
            ),
          ],
        ),
        AppMoneyInput.amount(
          controller: value,
          amountLabel: percent ? PosKeys.percentage : PosKeys.discountAmount,
          onSubmitted: _confirm,
          onAmountChanged: (_) {
            if (invalid) setState(() => invalid = false);
          },
        ),
        if (invalid) const AppText(PosKeys.invalidAmount),
      ],
    ),
    actions: [
      AppButton(
        PosKeys.cancel,
        onPressed: () => Navigator.pop(context),
        variant: AppButtonVariant.outlined,
      ),
      AppButton(PosKeys.confirm, onPressed: _confirm),
    ],
  );
}
