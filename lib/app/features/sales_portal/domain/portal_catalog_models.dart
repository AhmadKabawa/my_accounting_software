import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

import 'portal_common.dart';

enum PortalSort { name, priceAsc, priceDesc, newest }

final class PortalCatalogQuery implements PagedQuery<PortalCatalogQuery> {
  const PortalCatalogQuery({
    this.search = '',
    this.categoryIds = const {},
    this.brandIds = const {},
    this.colorIds = const {},
    this.sizeIds = const {},
    this.genderIds = const {},
    this.ageGroupIds = const {},
    this.sportIds = const {},
    this.seasonIds = const {},
    this.priceMin,
    this.priceMax,
    this.onlyAvailable = false,
    this.sort = PortalSort.name,
    this.limit = 24,
    this.offset = 0,
  }) : assert(limit > 0 && limit <= 60),
       assert(offset >= 0);
  @override
  final String search;
  final Set<int> categoryIds, brandIds, colorIds, sizeIds;
  final Set<int> genderIds, ageGroupIds, sportIds, seasonIds;
  final Money? priceMin, priceMax;
  final bool onlyAvailable;
  final PortalSort sort;
  final int limit, offset;
  @override
  int get page => offset ~/ limit + 1;
  @override
  int get pageSize => limit;
  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      categoryIds.isNotEmpty ||
      brandIds.isNotEmpty ||
      colorIds.isNotEmpty ||
      sizeIds.isNotEmpty ||
      genderIds.isNotEmpty ||
      ageGroupIds.isNotEmpty ||
      sportIds.isNotEmpty ||
      seasonIds.isNotEmpty ||
      priceMin != null ||
      priceMax != null ||
      onlyAvailable;

  @override
  PortalCatalogQuery withSearch(String value) =>
      copyWith(search: value.trim(), offset: 0);
  @override
  PortalCatalogQuery withPage(int value) =>
      copyWith(offset: (value - 1) * limit);
  PortalCatalogQuery withPageSize(int value) =>
      copyWith(limit: value, offset: 0);
  @override
  PortalCatalogQuery cleared() => PortalCatalogQuery(limit: limit, sort: sort);

  PortalCatalogQuery copyWith({
    String? search,
    Set<int>? categoryIds,
    Set<int>? brandIds,
    Set<int>? colorIds,
    Set<int>? sizeIds,
    Set<int>? genderIds,
    Set<int>? ageGroupIds,
    Set<int>? sportIds,
    Set<int>? seasonIds,
    Money? priceMin,
    bool clearPriceMin = false,
    Money? priceMax,
    bool clearPriceMax = false,
    bool? onlyAvailable,
    PortalSort? sort,
    int? limit,
    int? offset,
  }) => PortalCatalogQuery(
    search: search ?? this.search,
    categoryIds: categoryIds ?? this.categoryIds,
    brandIds: brandIds ?? this.brandIds,
    colorIds: colorIds ?? this.colorIds,
    sizeIds: sizeIds ?? this.sizeIds,
    genderIds: genderIds ?? this.genderIds,
    ageGroupIds: ageGroupIds ?? this.ageGroupIds,
    sportIds: sportIds ?? this.sportIds,
    seasonIds: seasonIds ?? this.seasonIds,
    priceMin: clearPriceMin ? null : priceMin ?? this.priceMin,
    priceMax: clearPriceMax ? null : priceMax ?? this.priceMax,
    onlyAvailable: onlyAvailable ?? this.onlyAvailable,
    sort: sort ?? this.sort,
    limit: limit ?? this.limit,
    offset: offset ?? this.offset,
  );
}

final class PortalProductSummary {
  const PortalProductSummary({
    required this.productId,
    required this.name,
    required this.colors,
    required this.variantCount,
    required this.stock,
    this.brand,
    this.categoryId,
    this.imageUrl,
    this.price,
    this.singleVariantId,
    this.matchedVariantId,
  });
  final int productId, variantCount;
  final String name;
  final PortalRef? brand;
  final int? categoryId, singleVariantId, matchedVariantId;
  final String? imageUrl;
  final PortalPriceRange? price;
  final List<PortalColor> colors;
  final PortalStock stock;
}

final class PortalFacetOption {
  const PortalFacetOption({
    required this.id,
    required this.name,
    required this.count,
    this.parentId,
  });
  final int id, count;
  final String name;
  final int? parentId;
}

final class PortalFacets {
  const PortalFacets({
    required this.categories,
    required this.brands,
    required this.colors,
    required this.sizes,
    required this.genders,
    required this.ageGroups,
    required this.sports,
    required this.seasons,
    required this.priceVisible,
    required this.availabilityFilterEnabled,
    this.price,
  });
  final List<PortalFacetOption> categories, brands, colors, sizes;
  final List<PortalFacetOption> genders, ageGroups, sports, seasons;
  final bool priceVisible, availabilityFilterEnabled;
  final PortalPriceRange? price;
}
