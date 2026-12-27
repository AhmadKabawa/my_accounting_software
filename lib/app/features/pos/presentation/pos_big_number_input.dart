import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';

/// Touch keypad augments the standard money input, without converting to
/// floating-point or preventing a physical keyboard from entering the value.
class BigNumberInput extends StatelessWidget {
  const BigNumberInput({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
  });
  final TextEditingController controller;
  final AppKey label;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: AppMoneyInput.amount(
          controller: controller,
          amountLabel: label,
          enabled: enabled,
        ),
      ),
      context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
      AppButton.raw(
        '123',
        onPressed: enabled ? () => _keypad(context) : null,
        variant: AppButtonVariant.outlined,
        size: AppButtonSize.large,
      ),
    ],
  );
  Future<void> _keypad(BuildContext context) async {
    var value = controller.text;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: AppText(label),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText.raw(value, type: AppTextType.amountKpi),
              for (final row in [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['.', '0', '⌫'],
              ])
                Row(
                  children: [
                    for (final key in row)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.all(context.ui.spacing.xs),
                          child: AppButton.raw(
                            key,
                            onPressed: () => setState(() {
                              if (key == '⌫') {
                                if (value.isNotEmpty)
                                  value = value.substring(0, value.length - 1);
                              } else if (key != '.' || !value.contains('.')) {
                                value += key;
                              }
                            }),
                            size: AppButtonSize.large,
                            variant: AppButtonVariant.outlined,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          actions: [
            AppButton(
              PosKeys.clear,
              onPressed: () => setState(() => value = ''),
              variant: AppButtonVariant.text,
            ),
            AppButton(
              PosKeys.cancel,
              onPressed: () => Navigator.pop(context),
              variant: AppButtonVariant.outlined,
            ),
            AppButton(
              PosKeys.confirm,
              onPressed: () => Navigator.pop(context, value),
            ),
          ],
        ),
      ),
    );
    if (result != null) controller.text = result;
  }
}
