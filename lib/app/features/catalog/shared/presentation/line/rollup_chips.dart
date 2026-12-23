import 'package:flutter/widgets.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_rollup_repository.dart';
import '../tasks/product_task_keys.dart';

class RollupChips extends StatelessWidget {
  const RollupChips({
    super.key,
    required this.rollups,
    this.unavailable = false,
  });

  final List<ProductRollup> rollups;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    if (rollups.isEmpty) {
      return unavailable
          ? const AppText(
              ProductTaskKeys.rollupsUnavailable,
              type: AppTextType.bodySmall,
            )
          : const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.ui.spacing.xs,
      children: [
        for (var index = 0; index < rollups.length && index < 2; index++)
          AppText.raw(
            index == 1 && rollups.length > 2
                ? '${_label(context, rollups[index])} · ${ProductTaskKeys.extraMeasures.tr(context: context, namedArgs: {'count': '${rollups.length - 2}'})}'
                : _label(context, rollups[index]),
            type: AppTextType.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }

  // The aggregate does not supply currency display precision. Preserve the
  // returned numeric scale instead of guessing the currency's rounding rule.
  String _amount(Decimal value) => value.scale <= MoneyRounding.maxDecimalPlaces
      ? AmountFormatter.formatDecimal(value, decimalPlaces: value.scale)
      : value.toString();

  String _label(BuildContext context, ProductRollup measure) {
    String tr(AppKey key, [Map<String, String> args = const {}]) =>
        key.tr(context: context, namedArgs: args);
    final title = tr(switch (measure.measure) {
      ProductRollupMeasure.price => ProductTaskKeys.price,
      ProductRollupMeasure.quantity => ProductTaskKeys.quantity,
      ProductRollupMeasure.averageCost => ProductTaskKeys.accountingCost,
      ProductRollupMeasure.lastPurchaseCost => ProductTaskKeys.lastPurchase,
      ProductRollupMeasure.purchaseUnitCost => ProductTaskKeys.purchaseUnitCost,
    });
    final low = measure.minimum;
    final high = measure.maximum;
    final value =
        (measure.total == null ? null : _amount(measure.total!)) ??
        (low == null
            ? tr(ProductTaskKeys.unknownValue)
            : measure.uniform
            ? tr(ProductTaskKeys.uniformValue, {'value': _amount(low)})
            : high == null || low == high
            ? _amount(low)
            : '${_amount(low)}–${_amount(high)}');
    return [
      '$title $value',
      if (measure.currencyId case final id?)
        tr(ProductTaskKeys.currencyReference, {'id': '$id'}),
      if (measure.unitId case final id?)
        tr(ProductTaskKeys.unitReference, {'id': '$id'}),
      if (measure.missingCount > 0)
        tr(ProductTaskKeys.missingValues, {'count': '${measure.missingCount}'}),
      if (measure.outOfStockCount > 0)
        tr(ProductTaskKeys.outOfStock, {'count': '${measure.outOfStockCount}'}),
    ].join(' · ');
  }
}
