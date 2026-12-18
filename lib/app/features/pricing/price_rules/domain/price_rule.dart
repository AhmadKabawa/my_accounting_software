enum PricingScopeType {
  all,
  productType,
  category,
  brand,
  tag,
  product,
  multiple,
}

class PriceRule {
  const PriceRule({
    required this.id,
    required this.name,
    required this.code,
    required this.calculationMethod,
    required this.percentage,
    required this.costBasis,
    required this.priority,
    required this.isActive,
    required this.productTypeId,
    required this.categoryId,
    required this.brandId,
    required this.productId,
    required this.priceListId,
    required this.priceListName,
    required this.targetCurrencyId,
    required this.targetCurrencyCode,
    required this.scopeLabels,
    this.updatedAt,
    this.tagId,
    this.linesCount = 1,
    this.targetsCount = 0,
    this.priceListIds = const [],
    this.isSystem = false,
    this.isForced = false,
    this.status = 'disabled',
    this.notes,
    this.targetsSummary = const {},
    this.validFrom,
    this.validTo,
    this.roundingIncrement,
    this.lineIsActive = true,
  });

  final int id;
  final String name;
  final String code;
  final String calculationMethod;
  final String percentage;
  final String costBasis;
  final int priority;
  final bool isActive;
  final int? productTypeId;
  final int? categoryId;
  final int? brandId;
  final int? productId;
  final int? tagId;
  final int? priceListId;
  final String? priceListName;
  final int? targetCurrencyId;
  final String? targetCurrencyCode;
  final List<String> scopeLabels;

  /// `price_rules` has no `created_at` column; `updated_at` (+std) is the
  /// only timestamp the table exposes.
  final DateTime? updatedAt;
  final int linesCount;
  final int targetsCount;
  final List<int> priceListIds;
  final bool isSystem;
  final bool isForced;
  final String? notes;
  final Map<String, int> targetsSummary;
  final DateTime? validFrom;
  final DateTime? validTo;
  final String status;
  final String? roundingIncrement;
  final bool lineIsActive;

  PricingScopeType get scopeType {
    if (targetsCount > 1) return PricingScopeType.multiple;
    final ids = [
      productTypeId,
      categoryId,
      brandId,
      productId,
      tagId,
    ].whereType<int>();
    if (ids.length > 1) return PricingScopeType.multiple;
    if (ids.isEmpty) return PricingScopeType.all;
    if (productTypeId != null) return PricingScopeType.productType;
    if (categoryId != null) return PricingScopeType.category;
    if (brandId != null) return PricingScopeType.brand;
    if (tagId != null) return PricingScopeType.tag;
    return PricingScopeType.product;
  }

  String get scopeLabel =>
      scopeLabels.isEmpty ? 'all' : scopeLabels.join(' · ');
}
