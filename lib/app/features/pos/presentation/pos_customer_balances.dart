import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosCustomerBalances extends StatelessWidget {
  const PosCustomerBalances({super.key, required this.controller});
  final PosController controller;

  @override
  Widget build(BuildContext context) {
    final info = controller.customerContext;
    if (info == null) return const SizedBox.shrink();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      children: [
        if (posRows(info['balances'] ?? []).isNotEmpty)
          const AppText(PosKeys.previousBalance, type: AppTextType.bodySmall),
        for (final balance in posRows(info['balances'] ?? []))
          posMoney(
            controller,
            Money.fromRaw(balance['balance'], balance['currency_id'] as int),
          ),
        if (info['credit_limit'] != null &&
            info['credit_limit_currency_id'] != null) ...[
          const AppText(PosKeys.creditLimit, type: AppTextType.bodySmall),
          posMoney(
            controller,
            Money.fromRaw(
              info['credit_limit'],
              info['credit_limit_currency_id'] as int,
            ),
          ),
        ],
      ],
    );
  }
}
