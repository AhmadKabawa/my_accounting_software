import 'package:decimal/decimal.dart';

import '../domain/product_rollup_repository.dart';

abstract final class ProductRollupModel {
  static ProductRollup fromJson(Map<String, dynamic> row) {
    Decimal? decimal(String key) =>
        row[key] == null ? null : Decimal.parse(row[key].toString());
    return ProductRollup(
      productId: row['product_id'] as int,
      measure: ProductRollupMeasure.values.firstWhere(
        (measure) => measure.code == row['measure'],
      ),
      currencyId: row['currency_id'] as int?,
      currencyCode: row['currency_code'] as String?,
      unitId: row['unit_id'] as int?,
      priceListId: row['price_list_id'] as int?,
      minimum: decimal('minimum'),
      maximum: decimal('maximum'),
      total: decimal('total'),
      distinctCount: row['distinct_count'] as int,
      missingCount: row['missing_count'] as int,
      variantCount: row['variant_count'] as int,
      outOfStockCount: row['out_of_stock_count'] as int,
      variantIds: Set.unmodifiable(
        (row['variant_ids'] as List? ?? const []).cast<int>(),
      ),
    );
  }
}
