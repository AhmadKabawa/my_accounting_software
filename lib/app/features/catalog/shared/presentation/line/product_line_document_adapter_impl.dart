import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_line_adapter.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_rollup_repository.dart';
import 'product_line.dart';
import 'product_line_profile.dart';

class ProductLineDocumentAdapterImpl
    implements ProductLineDocumentAdapter, ProductCostLineAdapter {
  const ProductLineDocumentAdapterImpl();

  @override
  Widget invoiceLine({
    required Widget identity,
    List<({AppKey label, Widget value})> fields = const [],
    bool expanded = false,
    VoidCallback? onToggle,
    AppKey? detailsLabel,
  }) => ProductLine(
    profile: const ProductLineProfile(
      measures: {},
      detail: ProductLineDetail.variants,
    ),
    identity: Builder(
      builder: (context) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.ui.spacing.lg,
        runSpacing: context.ui.spacing.sm,
        children: [
          identity,
          for (final field in fields)
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppText(field.label, type: AppTextType.bodySmall),
                field.value,
              ],
            ),
        ],
      ),
    ),
    rollups: const [],
    expanded: expanded,
    onToggle: onToggle,
    detailsActionKey: detailsLabel,
  );

  @override
  Widget costLine({
    required int productId,
    required Widget identity,
    required List<ProductCostMeasure> measures,
    required bool expanded,
    required VoidCallback onToggle,
    required ValueChanged<Set<int>>? onOpenCost,
  }) => ProductLine(
    profile: ProductLineProfile.costs,
    identity: identity,
    rollups: [
      for (final measure in measures)
        ProductRollup(
          productId: productId,
          measure: switch (measure.kind) {
            ProductCostMeasureKind.average => ProductRollupMeasure.averageCost,
            ProductCostMeasureKind.lastPurchase =>
              ProductRollupMeasure.lastPurchaseCost,
          },
          currencyId: measure.currencyId,
          currencyCode: measure.currencyCode,
          minimum: measure.minimum,
          maximum: measure.maximum,
          distinctCount: measure.distinctCount,
          missingCount: measure.missingCount,
          variantCount: measure.variantCount,
          outOfStockCount: 0,
          variantIds: measure.variantIds,
        ),
    ],
    expanded: expanded,
    showAllMeasures: expanded,
    onToggle: onToggle,
    actionForMeasure: (measure) =>
        onOpenCost == null ||
            measure.variantIds.isEmpty ||
            measure.variantIds.length != measure.variantCount
        ? null
        : () => onOpenCost(measure.variantIds),
  );

  @override
  Widget stockCountLine({
    required Widget identity,
    required bool expanded,
    required VoidCallback onToggle,
  }) => ProductLine(
    profile: const ProductLineProfile(
      measures: {},
      detail: ProductLineDetail.matrix,
    ),
    identity: identity,
    rollups: const [],
    expanded: expanded,
    onToggle: onToggle,
  );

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
