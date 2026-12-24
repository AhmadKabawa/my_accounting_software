import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import '../../domain/product_rollup_repository.dart';
import '../../domain/product_variant_facts_repository.dart';
import 'rollup_chips.dart';

class ProductVariantFactChips extends StatelessWidget {
  const ProductVariantFactChips({
    super.key,
    required this.productId,
    required this.variantId,
    required this.facts,
    required this.actionForMeasure,
  });

  final int productId;
  final int variantId;
  final ProductVariantFacts facts;
  final VoidCallback? Function(ProductRollup) actionForMeasure;

  @override
  Widget build(BuildContext context) {
    final values = [
      (ProductRollupMeasure.price, facts.price, facts.priceCurrencyId, null),
      (ProductRollupMeasure.quantity, facts.quantity, null, facts.unitId),
      (
        ProductRollupMeasure.averageCost,
        facts.averageCost,
        facts.costCurrencyId,
        null,
      ),
      (
        ProductRollupMeasure.lastPurchaseCost,
        facts.lastPurchaseCost,
        facts.costCurrencyId,
        null,
      ),
    ];
    return RollupChips(
      rollups: [
        for (final (measure, amount, currency, unit) in values)
          if (amount != null) _asRollup(measure, amount, currency, unit),
      ],
      showAll: true,
      showUniformLabel: false,
      actionForMeasure: actionForMeasure,
    );
  }

  ProductRollup _asRollup(
    ProductRollupMeasure measure,
    Decimal amount,
    int? currency,
    int? unit,
  ) => ProductRollup(
    productId: productId,
    measure: measure,
    distinctCount: 1,
    missingCount: 0,
    variantCount: 1,
    outOfStockCount:
        measure == ProductRollupMeasure.quantity && amount <= Decimal.zero
        ? 1
        : 0,
    currencyId: currency,
    unitId: unit,
    minimum: amount,
    maximum: amount,
    total: measure == ProductRollupMeasure.quantity ? amount : null,
    variantIds: {variantId},
  );
}
