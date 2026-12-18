part of 'product_pricing_overview_section.dart';

extension _OverviewDraftQuery on _OverviewState {
  bool _draftMatchesSharedQuery(
    Map<String, Object?> row,
    SalesUnitsQuery? query,
  ) {
    if (query == null) return true;
    if (query.variantRecord == SalesUnitsVariantRecordFilter.saved)
      return false;
    final color = row['product_color_name']?.toString() ?? '';
    final size = row['size_name']?.toString() ?? '';
    final sku = row['sku']?.toString() ?? '';
    final variantName = row['variant_name']?.toString() ?? '';
    final search = query.search.trim().toLowerCase();
    if (search.isNotEmpty &&
        ![
          color,
          size,
          sku,
          variantName,
        ].any((value) => value.toLowerCase().contains(search))) {
      return false;
    }
    final colorId = row['product_color_id']?.toString();
    final colorTempId = row['product_color_temp_id']?.toString();
    if (query.colorKey != null &&
        query.colorKey != 'id:$colorId' &&
        query.colorKey != 'draft:$colorTempId' &&
        query.colorKey != colorId &&
        query.colorKey != colorTempId) {
      return false;
    }
    final sizeId = row['size_id'];
    if (query.sizeId != null && sizeId?.toString() != query.sizeId.toString()) {
      return false;
    }
    if (query.brokenReferenceOnly && color.isNotEmpty && size.isNotEmpty)
      return false;
    final active = row['is_active'] != false;
    if (query.status == SalesUnitsStatusFilter.active && !active) return false;
    if (query.status == SalesUnitsStatusFilter.inactive && active) return false;
    if (query.priceSource != SalesUnitsPriceSourceFilter.all) return false;
    if (query.priceIssue != SalesUnitsPriceIssueFilter.all &&
        query.priceIssue != SalesUnitsPriceIssueFilter.missingPrice) {
      return false;
    }
    return true;
  }
}
