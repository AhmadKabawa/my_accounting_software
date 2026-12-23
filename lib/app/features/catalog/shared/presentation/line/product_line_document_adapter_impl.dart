import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import '../../domain/product_rollup_repository.dart';
import 'product_line.dart';
import 'product_line_profile.dart';

class ProductLineDocumentAdapterImpl implements ProductLineDocumentAdapter {
  const ProductLineDocumentAdapterImpl();

  @override
  Widget purchaseLine({
    required int productId,
    required Widget identity,
    required List<({Decimal quantity, Money? unitCost})> lines,
    required bool showCosts,
    required bool expanded,
    required VoidCallback onToggle,
  }) {
    final costs = <int, List<Decimal>>{};
    if (showCosts) {
      for (final line in lines) {
        if (line.unitCost case final cost?) {
          costs.putIfAbsent(cost.currencyId, () => []).add(cost.amount);
        }
      }
    }
    return ProductLine(
      profile: ProductLineProfile.purchase,
      identity: identity,
      rollups: [
        ProductRollup(
          productId: productId,
          measure: ProductRollupMeasure.quantity,
          distinctCount: lines.map((line) => line.quantity).toSet().length,
          missingCount: 0,
          variantCount: lines.length,
          outOfStockCount: 0,
          total: lines.fold<Decimal>(
            Decimal.zero,
            (sum, line) => sum + line.quantity,
          ),
        ),
        for (final entry in costs.entries)
          _cost(productId, entry.key, entry.value, lines.length),
      ],
      expanded: expanded,
      onToggle: onToggle,
    );
  }

  ProductRollup _cost(int id, int currency, List<Decimal> values, int count) {
    final sorted = [...values]..sort();
    return ProductRollup(
      productId: id,
      measure: ProductRollupMeasure.purchaseUnitCost,
      currencyId: currency,
      minimum: sorted.first,
      maximum: sorted.last,
      distinctCount: values.toSet().length,
      missingCount: count - values.length,
      variantCount: count,
      outOfStockCount: 0,
    );
  }
}
