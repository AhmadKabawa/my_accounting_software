import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';

import '../domain/product_price_alerts.dart';

PriceAlertRow _alertRow(Map<String, dynamic> json) => PriceAlertRow(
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

ProductPriceAlerts _product(Map<String, dynamic> json) =>
      ProductPriceAlerts(
        productId: int.parse(json['product_id'].toString()),
        productName: (json['product_name'] ?? '').toString(),
        variantCount: int.parse(json['variant_count'].toString()),
        alerts: [
          for (final row in json['alerts'] as List? ?? const [])
            _alertRow(Map<String, dynamic>.from(row as Map)),
        ],
      );

PriceAlertsPage decodePriceAlertsPage(Map<String, dynamic> json) =>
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
            _product(Map<String, dynamic>.from(row as Map)),
        ],
      );
