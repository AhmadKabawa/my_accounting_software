import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';

/// One alert of one variant, always shown under its product.
class PriceAlertRow {
  const PriceAlertRow({
    required this.variantId,
    required this.sku,
    required this.alertType,
    required this.status,
    this.variantName,
    this.effectivePrice,
    this.currencyCode,
    this.fixedAmount,
    this.fixedCurrencyCode,
    this.rulePrice,
    this.difference,
    this.costBase,
    this.marginPercent,
    this.minMarginPercent,
  });

  final int variantId;
  final String sku, alertType;
  final PricingUiStatus status;
  final String? variantName,
      effectivePrice,
      currencyCode,
      fixedAmount,
      fixedCurrencyCode,
      rulePrice,
      difference,
      costBase,
      marginPercent,
      minMarginPercent;

}

class ProductPriceAlerts {
  const ProductPriceAlerts({
    required this.productId,
    required this.productName,
    required this.variantCount,
    required this.alerts,
  });

  final int productId, variantCount;
  final String productName;
  final List<PriceAlertRow> alerts;

  Set<int> get variantIds => {for (final row in alerts) row.variantId};

  /// Affected variants per alert type.
  Map<String, int> get typeCounts {
    final ids = <String, Set<int>>{};
    for (final row in alerts) {
      (ids[row.alertType] ??= {}).add(row.variantId);
    }
    return {for (final entry in ids.entries) entry.key: entry.value.length};
  }

}

class PriceAlertsPage {
  const PriceAlertsPage({
    required this.items,
    required this.totalCount,
    required this.allCount,
    required this.typeCounts,
    this.baseCurrencyCode,
  });

  final List<ProductPriceAlerts> items;
  final int totalCount, allCount;

  /// Products per alert type, over the whole search result.
  final Map<String, int> typeCounts;
  final String? baseCurrencyCode;

}
