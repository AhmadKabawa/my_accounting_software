import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';

ReturnKeys settlementLabel(ReturnSettlement method) => switch (method) {
  ReturnSettlement.supplierCredit => ReturnKeys.credit,
  ReturnSettlement.cashRefund => ReturnKeys.refund,
};

Widget returnStatus(ReturnStatus status) => AppBadge(
  label: returnStatusKey(status.code),
  tone: status == ReturnStatus.posted
      ? AppBadgeTone.success
      : AppBadgeTone.neutral,
);

CurrencyDisplay returnCurrency(int currency, String? code) =>
    CurrencyDisplay(currencyId: currency, decimalPlaces: 4, label: code);

Widget returnAmount(
  Money? amount,
  String? code, {
  bool saved = false,
  AppTextType textType = AppTextType.bodyMedium,
}) {
  if (amount == null || code == null) return const AppText(CommonKeys.noValue);
  final currency = returnCurrency(amount.currencyId, code);
  return saved
      ? AppBatchedMoneyText.resolved(
          money: amount,
          currency: currency,
          textType: textType,
        )
      : AppBatchedMoneyText(
          money: amount,
          currency: currency,
          keepNative: true,
          textType: textType,
        );
}

class ReturnField extends StatelessWidget {
  const ReturnField(this.label, this.value, {super.key});
  final AppKey label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: context.ui.spacing.xs,
    children: [
      AppText(label, type: AppTextType.bodySmall),
      value,
    ],
  );
}
