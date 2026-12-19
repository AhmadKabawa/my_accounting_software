import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class PartyBalanceView extends StatelessWidget {
  const PartyBalanceView({
    super.key, required this.rows, this.allowed = false, this.detail = false,
  });
  final List<PartyBalance> rows;
  final bool allowed;
  final bool detail;

  @override
  Widget build(BuildContext context) {
    if (!allowed || rows.isEmpty) {
      return const AppText(CommonKeys.noValue);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows) ...[
          AppText.raw(row.currencyCode),
          const AppText(CommonKeys.noValue),
          if (detail) ...[
            const AppText(PartyKeys.debit),
            AppText.raw(row.debit.toPlainString()),
            const AppText(PartyKeys.creditTotal),
            AppText.raw(row.credit.toPlainString()),
            context.ui.spacing.gap(AppSpacing.sm),
          ],
        ],
        if (detail) const AppText(PartyKeys.balanceUnavailable),
      ],
    );
  }
}
