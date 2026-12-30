import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

/// Direct inline invoice discount editor with a single % / amount toggle button.
class PosInlineDiscount extends StatefulWidget {
  const PosInlineDiscount({
    super.key,
    required this.controller,
    required this.onApplied,
    this.index,
  });

  final PosController controller;
  final VoidCallback onApplied;
  final int? index;

  @override
  State<PosInlineDiscount> createState() => _PosInlineDiscountState();
}

class _PosInlineDiscountState extends State<PosInlineDiscount> {
  final _input = TextEditingController();
  bool _percent = false;
  bool _invalid = false;

  PosController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    final index = widget.index;
    final current = index == null
        ? c.basket?.discount ?? '0'
        : c.basket!.lines[index].discount.toString();
    if (current != '0') _input.text = current;
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final text = _input.text.trim();
    if (!c.editable || !c.can('sales.discount')) return;
    final index = widget.index;
    try {
      final n = text.isEmpty ? Decimal.zero : posDecimal(posNumber(text));
      final amount = MoneyRounding(
        decimalPlaces: 4,
      ).apply(
        _percent ? n * c.gross(index: index) * Decimal.parse('0.01') : n,
      );
      if (n.sign < 0 ||
          amount > c.discountAllowance(index: index) ||
          (_percent && n > Decimal.fromInt(100))) {
        setState(() => _invalid = true);
        return;
      }
      setState(() => _invalid = false);
      await c.discount(amount, index: index);
      widget.onApplied();
    } catch (_) {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode =
        c.currencies[c.basket!.currency]?['code']?.toString() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppButton.raw(
              _percent ? '%' : (currencyCode.isEmpty ? '#' : currencyCode),
              onPressed: c.editable
                  ? () {
                      setState(() {
                        _percent = !_percent;
                        _invalid = false;
                        _input.clear();
                      });
                    }
                  : null,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
            ),
            SizedBox(width: context.ui.spacing.xs),
            Expanded(
              child: AppTextField(
                controller: _input,
                labelKey: _percent
                    ? PosKeys.percentage
                    : PosKeys.discountAmount,
                enabled: c.editable,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textDirection: TextDirection.ltr,
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
                onSubmitted: _apply,
              ),
            ),
            SizedBox(width: context.ui.spacing.xs),
            AppIconButton(
              AppIcons.check,
              tooltipKey: PosKeys.confirm,
              onPressed: c.editable ? _apply : null,
              size: AppButtonSize.small,
              variant: AppButtonVariant.primary,
            ),
          ],
        ),
        if (_invalid) ...[
          context.ui.spacing.gap(AppSpacing.xs),
          AppText(
            PosKeys.invalidAmount,
            type: AppTextType.bodySmall,
            color: Theme.of(context).colorScheme.error,
          ),
        ],
      ],
    );
  }
}
