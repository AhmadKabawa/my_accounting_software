class PriceList {
  const PriceList({
    required this.id,
    required this.name,
    required this.code,
    required this.currencyId,
    required this.currencyCode,
    required this.currencyName,
    required this.priceType,
    required this.isDefault,
    required this.isActive,
    this.updatedAt,
    this.mergedIntoId,
  });

  final int id;
  final String name;
  final String code;
  final int currencyId;
  final String currencyCode;
  final String currencyName;
  final String priceType;
  final bool isDefault;
  final bool isActive;

  /// `price_lists` has no `created_at` column; `updated_at` (+std) is the
  /// only timestamp the table exposes.
  final DateTime? updatedAt;
  final int? mergedIntoId;
}
