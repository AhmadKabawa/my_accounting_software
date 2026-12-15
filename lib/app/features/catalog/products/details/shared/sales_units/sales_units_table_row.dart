import 'sales_units_row_key.dart';

/// Normalized row envelope shared by all Sales Units tab column sets.
/// A null payload is permitted for a draft row in read-only price/quantity
/// projections that do not yet have a persisted domain record.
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
  });

  final SalesUnitsRowKey key;
  final T? data;
  final bool isActive;
  final String identityLabel;
  final String? colorName;
  final String? sizeName;
  final String? unitName;
  final String? swatchHex;

  bool get isDraft => key is DraftSalesUnitsRowKey;
}
