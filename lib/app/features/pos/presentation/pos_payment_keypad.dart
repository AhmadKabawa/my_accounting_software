import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';

/// A keypad edits the selected tender's exact decimal text.
class PosPaymentKeypad extends StatelessWidget {
  const PosPaymentKeypad({
    super.key,
    required this.amount,
    required this.onKey,
    required this.onRemaining,
    required this.enabled,
  });
  final TextEditingController? amount;
  final ValueChanged<String> onKey;
  final VoidCallback? onRemaining;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: AppSpacing.sm,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (amount != null)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: amount!,
            builder: (_, value, _) => AppText.raw(
              value.text.isEmpty ? '0' : value.text,
              type: AppTextType.amountKpi,
              textAlign: TextAlign.end,
            ),
          ),
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['.', '0', '⌫'],
        ])
          Row(
            textDirection: TextDirection.ltr,
            children: [
              for (final key in row)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(context.ui.spacing.xs),
                    child: key == '⌫'
                        ? AppIconButton(
                            AppIcons.backspace,
                            tooltipKey: PosKeys.delete,
                            onPressed: enabled ? () => onKey(key) : null,
                            variant: AppButtonVariant.outlined,
                            size: AppButtonSize.small,
                            density: AppDensity.compact,
                          )
                        : AppButton.raw(
                            key,
                            onPressed: enabled ? () => onKey(key) : null,
                            variant: AppButtonVariant.outlined,
                            size: AppButtonSize.medium,
                          ),
                  ),
                ),
            ],
          ),
        AppButton(
          PosKeys.exact,
          onPressed: onRemaining,
          variant: AppButtonVariant.outlined,
          expand: true,
        ),
      ],
    ),
  );
}
