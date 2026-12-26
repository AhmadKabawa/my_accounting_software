import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_keys.dart';

Widget adjustmentText(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget adjustmentStatus(BalanceAdjustment row) => AppBadge(
  label: AdjustmentKeys.statusKey(row.status),
  tone: row.draft
      ? AppBadgeTone.neutral
      : row.posted
      ? AppBadgeTone.success
      : AppBadgeTone.info,
);
Widget adjustmentAmount(BalanceAdjustment row) => row.draft
    ? AppBatchedMoneyText(
        money: row.amount,
        currency: row.currency.display,
        keepNative: true,
      )
    : AppBatchedMoneyText.resolved(
        money: row.amount,
        currency: row.currency.display,
      );

Widget adjustmentSummary(
  AdjustmentCurrency? currency,
  Money? before,
  AdjustmentDraft? draft,
) {
  Widget value(AppKey label, Money? money) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(label),
      if (money == null || currency == null)
        const AppText(AdjustmentKeys.unavailable)
      else ...[
        AppBatchedMoneyText.resolved(
          money: money.abs(),
          currency: currency.display,
        ),
        AppText(
          money.isPositive
              ? AdjustmentKeys.owedBy
              : money.isNegative
              ? AdjustmentKeys.owedTo
              : AdjustmentKeys.settled,
        ),
      ],
    ],
  );
  return AppMoneyDisplayBatch(
    amounts: const [],
    kind: AppMoneyBatchKind.book,
    child: Wrap(
      children: [
        value(AdjustmentKeys.before, before),
        value(AdjustmentKeys.delta, draft?.delta),
        value(AdjustmentKeys.after, draft?.after(before)),
      ],
    ),
  );
}
