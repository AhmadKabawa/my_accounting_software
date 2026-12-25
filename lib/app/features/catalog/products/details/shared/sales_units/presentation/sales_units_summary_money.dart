import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';

Widget salesUnitsSummaryMoney(
  SalesUnitsSummaryReport report,
  Money money,
  ProductPricingPriceList list,
) {
  final metadata = report.currenciesById[money.currencyId];
  var rounding = MoneyRoundingMethod.halfUp;
  final code = metadata?.roundingMethod;
  if (code != null) {
    try {
      rounding = MoneyRoundingMethod.fromCode(code);
    } on FormatException {
      rounding = MoneyRoundingMethod.halfUp;
    }
  }
  return AppBatchedMoneyText(
    money: money,
    currency: CurrencyDisplay(
      currencyId: money.currencyId,
      decimalPlaces: metadata?.decimalPlaces ?? 2,
      roundingMethod: rounding,
      label:
          metadata?.code ??
          (money.currencyId == list.currencyId
              ? list.currencyCode
              : money.currencyId.toString()),
    ),
  );
}

Widget salesUnitsSummaryMoneyLine(
  BuildContext context,
  List<Widget> children,
) => Wrap(
  spacing: context.ui.spacing.xs,
  runSpacing: context.ui.spacing.xs,
  children: children,
);
