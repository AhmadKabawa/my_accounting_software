import 'package:flutter/widgets.dart';

import '../../../foundation/formatters/fx_rate_input_formatter.dart';
import '../../../foundation/money/fx_rate.dart';
import '../../../localization/keys/money_keys.dart';
import '../../../localization/translations/app_key.dart';
import '../app_badge/app_badge.dart';
import '../app_icon/app_icon.dart';

class AppFxRateBadge extends StatelessWidget {
  const AppFxRateBadge({super.key, required this.side, this.amount});
  final FxRateSide side;
  final Object? amount;

  @override
  Widget build(BuildContext context) => AppBadge(
    label: amount == null ? fxRateSideLabel(side) : MoneyKeys.rateWithSide,
    labelArgs: amount == null
        ? null
        : {
            'side': fxRateSideLabel(side).tr(context: context),
            'rate': FxRateInputFormatter.group(formatFxRate(amount!)),
          },
    icon: switch (side) {
      FxRateSide.buy => AppIcons.sortDescending,
      FxRateSide.sell => AppIcons.sortAscending,
      FxRateSide.book => AppIcons.sale,
      FxRateSide.manual => null,
    },
    tone: switch (side) {
      FxRateSide.buy => AppBadgeTone.info,
      FxRateSide.sell => AppBadgeTone.success,
      FxRateSide.book => AppBadgeTone.neutral,
      FxRateSide.manual => AppBadgeTone.warning,
    },
  );
}

MoneyKeys fxRateSideLabel(FxRateSide side) => switch (side) {
  FxRateSide.buy => MoneyKeys.buy,
  FxRateSide.book => MoneyKeys.book,
  FxRateSide.sell => MoneyKeys.sell,
  FxRateSide.manual => MoneyKeys.manual,
};
