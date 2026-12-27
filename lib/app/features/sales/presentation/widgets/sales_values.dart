import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/badge_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';

AppKey paymentLabel(String value) => switch (value) {
  'PAID' => BadgeKeys.paid,
  'PARTIAL' => BadgeKeys.partial,
  'UNPAID' => BadgeKeys.unpaid,
  _ => BadgeKeys.unknown,
};

SalesKeys refundLabel(RefundMethod value) => switch (value) {
  RefundMethod.cash => SalesKeys.cash,
  RefundMethod.credit => SalesKeys.credit,
};

SalesKeys conditionLabel(ReturnCondition value) => switch (value) {
  ReturnCondition.sellable => SalesKeys.sellable,
  ReturnCondition.damaged => SalesKeys.damaged,
  ReturnCondition.defective => SalesKeys.defective,
};

AppKey paymentMethod(SalesHistoryPayment payment) {
  if (payment.type == 'ADVANCE_APPLICATION') return SalesKeys.advance;
  if (payment.type == 'REFUND') return SalesKeys.cash;
  return tenderMethod(payment.method);
}

AppKey tenderMethod(String? method) => switch (method) {
  'CASH' => SalesKeys.cashPayment,
  'CARD' => SalesKeys.card,
  'BANK_TRANSFER' => SalesKeys.bankTransfer,
  'CHEQUE' => SalesKeys.cheque,
  'E_WALLET' => SalesKeys.wallet,
  _ => BadgeKeys.unknown,
};

Widget saleAmount(
  SalesHistoryRow row, {
  Money? value,
  bool prominent = false,
}) => AppBatchedMoneyText.resolved(
  money: value ?? row.total,
  currency: row.currency,
  textType: prominent ? AppTextType.amountKpi : AppTextType.amountTable,
);

Widget saleBadge(SalesHistoryRow row) => AppBadge(
  label: row.refundMethod == null
      ? paymentLabel(row.paymentStatus)
      : refundLabel(row.refundMethod!),
  tone: row.paymentStatus == 'PAID'
      ? AppBadgeTone.success
      : AppBadgeTone.neutral,
);

final _arabicDigits = RegExp('[٠-٩۰-۹]');

String salesWesternDigits(String text) =>
    text.replaceAllMapped(_arabicDigits, (match) {
      final digit = match[0]!.codeUnitAt(0);
      final zero = digit >= 0x06F0 ? 0x06F0 : 0x0660;
      return (digit - zero).toString();
    });

String salesDateLabel(
  BuildContext context,
  DateTime date, {
  bool dateOnly = false,
}) {
  final locale = MaterialLocalizations.of(context);
  return salesWesternDigits(
    dateOnly
        ? AppDateFormatter.formatDate(date, localizations: locale)
        : AppDateFormatter.format(date, localizations: locale),
  );
}

Widget salesDate(
  BuildContext context,
  DateTime date, {
  bool dateOnly = false,
}) => saleNumber(salesDateLabel(context, date, dateOnly: dateOnly));

Widget saleNumber(String value) =>
    AppText.raw(value, type: AppTextType.docCode);
