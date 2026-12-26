import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../domain/payroll.dart';
import 'payroll_keys.dart';

Widget payrollMoney(PayrollData? data, Money? money, {bool posted = true}) {
  final currency = data?.currencies[money?.currencyId];
  if (money == null || currency == null)
    return const AppText(CommonKeys.noValue);
  return posted
      ? AppBatchedMoneyText.resolved(money: money, currency: currency)
      : AppBatchedMoneyText(money: money, currency: currency);
}

Widget payrollStatus(PayrollEmployee employee) =>
    switch (employee.accrual?.remaining.isPositive) {
      null => const AppBadge(
        label: PayrollKeys.notPosted,
        tone: AppBadgeTone.neutral,
      ),
      true => const AppBadge(
        label: PayrollKeys.outstanding,
        tone: AppBadgeTone.warning,
      ),
      false => const AppBadge(
        label: PayrollKeys.settled,
        tone: AppBadgeTone.success,
      ),
    };

Iterable<PayrollAdvance> payrollAdvances(
  PayrollData? data,
  PayrollEmployee employee,
) => data?.advances.where((row) => row.employee == employee.id) ?? const [];
