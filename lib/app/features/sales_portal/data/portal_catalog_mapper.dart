import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import '../domain/portal_catalog_models.dart';
import '../domain/portal_common.dart';
import '../domain/portal_product_models.dart';
import 'portal_rpc.dart';

CurrencyDisplay? portalCurrency(PortalJson? j) => j == null
    ? null
    : CurrencyDisplay(
        currencyId: portalInt(j['currency_id']),
        decimalPlaces: portalInt(j['decimal_places']),
        roundingMethod: MoneyRoundingMethod.fromCode(j['rounding_method']),
        label: j['code'],
      );

PaginatedResult<T> portalPage<T>(
  PortalJson j,
  int page,
  int size,
  T Function(PortalJson) parse,
) {
  final total = portalInt(j['total']);
  return PaginatedResult(
    items: portalRows(j['items']).map(parse).toList(),
    totalCount: total,
    currentPage: page,
    totalPages: total == 0 ? 1 : (total + size - 1) ~/ size,
  );
}

abstract final class PortalCatalogMapper {
  static PortalJson query(PortalCatalogQuery q) => {
    'q': q.search.trim(),
    'limit': q.limit,
    'offset': q.offset,
    'category_ids': q.categoryIds.toList(),
    'brand_ids': q.brandIds.toList(),
    'color_ids': q.colorIds.toList(),
    'size_ids': q.sizeIds.toList(),
    'gender_ids': q.genderIds.toList(),
    'age_group_ids': q.ageGroupIds.toList(),
    'season_ids': q.seasonIds.toList(),
    'sport_ids': q.sportIds.toList(),
    if (q.priceMin != null) 'price_min': q.priceMin!.amount.toString(),
    if (q.priceMax != null) 'price_max': q.priceMax!.amount.toString(),
    'only_available': q.onlyAvailable,
    'sort': switch (q.sort) {
      PortalSort.priceAsc => 'price_asc',
      PortalSort.priceDesc => 'price_desc',
      _ => q.sort.name,
    },
  };
  static PortalStock stock(PortalJson s) => switch (s['mode']) {
    'exact' => PortalExactStock(Decimal.parse(s['quantity'].toString())),
    'level' => PortalLevelStock(PortalStockLevel.values.byName(s['level'])),
    'hidden' => const PortalHiddenStock(),
    _ => throw const FormatException('Unknown stock mode'),
  };
  static PortalRef? _ref(PortalJson? j) =>
      j == null ? null : PortalRef(id: portalInt(j['id']), name: j['name']);
  static PortalPriceRange? _range(PortalJson? j) => j == null
      ? null
      : PortalPriceRange(
          min: Money.fromRaw(j['min'], portalInt(j['currency_id'])),
          max: Money.fromRaw(j['max'], portalInt(j['currency_id'])),
          currency: portalCurrency(j['currency']),
        );
  static List<PortalColor> _colors(PortalJson j) => [
    for (final c in portalRows(j['colors']))
      PortalColor(
        productColorId: portalInt(c['product_color_id']),
        name: c['name'],
        hex: c['hex'],
        imageUrls: List<String>.from(c['image_urls'] ?? const []),
      ),
  ];
  static PortalProductSummary summary(PortalJson j) => PortalProductSummary(
    productId: portalInt(j['product_id']),
    name: j['name'],
    brand: _ref(j['brand']),
    categoryId: optionalInt(j['category_id']),
    imageUrl: j['image_url'],
    price: _range(j['price']),
    colors: _colors(j),
    variantCount: portalInt(j['variant_count']),
    singleVariantId: optionalInt(j['single_variant_id']),
    matchedVariantId: optionalInt(j['matched_variant_id']),
    stock: stock(j['stock']),
  );
  static PortalFacets facets(PortalJson j) {
    List<PortalFacetOption> options(String key) => [
      for (final f in portalRows(j[key]))
        PortalFacetOption(
          id: portalInt(f['id']),
          name: f['name'],
          parentId: optionalInt(f['parent_id']),
          count: portalInt(f['count']),
        ),
    ];
    return PortalFacets(
      categories: options('categories'),
      brands: options('brands'),
      colors: options('colors'),
      sizes: options('sizes'),
      genders: options('genders'),
      ageGroups: options('age_groups'),
      sports: options('sports'),
      seasons: options('seasons'),
      priceVisible: j['price_visible'],
      availabilityFilterEnabled: j['availability_filter_enabled'],
      price: _range(j['price']),
    );
  }

  static PortalProductDetails details(PortalJson j) {
    final p = j['product'] as PortalJson;
    List<String> names(String key) => List<String>.from(p[key]);
    return PortalProductDetails(
      id: portalInt(p['id']),
      name: p['name'],
      brand: _ref(p['brand']),
      category: _ref(p['category']),
      modelCode: p['model_code'],
      description: p['description'],
      seasons: names('seasons'),
      sports: names('sports'),
      genders: names('genders'),
      ageGroups: names('age_groups'),
      currency: portalCurrency(j['currency']),
      priceListId: optionalInt(j['price_list_id']),
      otherBranchesEnabled: j['other_branches_enabled'],
      colors: _colors(j),
      images: [
        for (final i in portalRows(j['images']))
          PortalImage(
            url: i['url'],
            alt: i['alt'],
            isPrimary: i['is_primary'],
            productColorId: optionalInt(i['product_color_id']),
          ),
      ],
      sizes: [
        for (final s in portalRows(j['sizes']))
          PortalSize(
            sizeId: portalInt(s['size_id']),
            name: s['name'],
            sortOrder: portalInt(s['sort_order']),
          ),
      ],
      variants: [
        for (final v in portalRows(j['variants']))
          PortalVariant(
            variantId: portalInt(v['variant_id']),
            sku: v['sku'],
            productColorId: optionalInt(v['product_color_id']),
            sizeId: optionalInt(v['size_id']),
            barcode: v['barcode'],
            stock: stock(v['stock']),
            selectable: v['selectable'],
            price: v['price'] == null
                ? null
                : Money.fromRaw(
                    v['price']['amount'],
                    portalInt(v['price']['currency_id']),
                  ),
          ),
      ],
      materials: [
        for (final m in portalRows(j['materials']))
          (
            name: m['name'] as String,
            percentage: m['percentage']?.toString() ?? '',
          ),
      ],
      fabrics: [
        for (final f in portalRows(j['fabrics']))
          (
            fabricTypeId: portalInt(f['fabric_type_id']),
            name: f['name'] as String,
            isPrimary: f['is_primary'] as bool,
            notes: f['notes'] as String?,
          ),
      ],
      care: [
        for (final c in portalRows(j['care']))
          (
            name: c['name'] as String,
            icon: c['icon'] as String?,
            notes: c['notes'] as String?,
          ),
      ],
    );
  }
}
