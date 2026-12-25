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

  factory PriceAlertRow.fromJson(Map<String, dynamic> json) => PriceAlertRow(
    variantId: int.parse(json['variant_id'].toString()),
    sku: (json['sku'] ?? '').toString(),
    alertType: (json['alert_type'] ?? '').toString(),
    status: PricingUiStatus.fromServer(json['status']),
    variantName: json['variant_name']?.toString(),
    effectivePrice: json['effective_price']?.toString(),
    currencyCode: json['currency_code']?.toString(),
    fixedAmount: json['fixed_amount']?.toString(),
    fixedCurrencyCode: json['fixed_currency_code']?.toString(),
    rulePrice: json['rule_price']?.toString(),
    difference: json['difference']?.toString(),
    costBase: json['cost_base']?.toString(),
    marginPercent: json['margin_percent']?.toString(),
    minMarginPercent: json['min_margin_percent']?.toString(),
  );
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

  factory ProductPriceAlerts.fromJson(Map<String, dynamic> json) =>
      ProductPriceAlerts(
        productId: int.parse(json['product_id'].toString()),
        productName: (json['product_name'] ?? '').toString(),
        variantCount: int.parse(json['variant_count'].toString()),
        alerts: [
          for (final row in json['alerts'] as List? ?? const [])
            PriceAlertRow.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
      );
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

  factory PriceAlertsPage.fromJson(Map<String, dynamic> json) =>
      PriceAlertsPage(
        totalCount: int.parse(json['total_count'].toString()),
        allCount: int.parse(json['all_count'].toString()),
        baseCurrencyCode: json['base_currency_code']?.toString(),
        typeCounts: {
          for (final entry in (json['type_counts'] as Map? ?? const {}).entries)
            entry.key.toString(): int.parse(entry.value.toString()),
        },
        items: [
          for (final row in json['items'] as List? ?? const [])
            ProductPriceAlerts.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
      );
}
