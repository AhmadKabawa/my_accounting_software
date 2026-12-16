import 'sales_units_row_key.dart';

/// Normalized row envelope shared by all Sales Units tab column sets.
/// A null payload is permitted for a draft row in read-only projections that
/// do not yet have a persisted domain record.
class SalesUnitsTableRow<T> {
  const SalesUnitsTableRow({
    required this.key,
    required this.isActive,
    required this.identityLabel,
    this.data,
    this.colorName,
    this.sizeName,
    this.unitName,
    this.swatchHex,
    this.sku,
    this.variantName,
    this.barcode,
    this.quantity,
    this.price,
    this.priceSource,
    this.cost,
    this.averageCost,
    this.lastPurchaseCost,
    this.margin,
    this.isDefault = false,
  });

  final SalesUnitsRowKey key;
  final T? data;
  final bool isActive;
  final String identityLabel;
  final String? colorName;
  final String? sizeName;
  final String? unitName;
  final String? swatchHex;
  final String? sku;
  final String? variantName;
  final String? barcode;
  final String? quantity;
  final String? price;
  final String? priceSource;
  final String? cost;
  final String? averageCost;
  final String? lastPurchaseCost;
  final String? margin;
  final bool isDefault;

  bool get isDraft => key is DraftSalesUnitsRowKey;
}
