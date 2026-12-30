import 'package:accounting_software/app/core/foundation/money/money.dart';

import 'portal_common.dart';

enum PortalSort { name, priceAsc, priceDesc, newest }

final class PortalCatalogQuery {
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
  });
  final String search;
  final Set<int> categoryIds, brandIds, colorIds, sizeIds;
  final Set<int> genderIds, ageGroupIds, sportIds, seasonIds;
  final Money? priceMin, priceMax;
  final bool onlyAvailable;
  final PortalSort sort;
  final int limit, offset;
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
