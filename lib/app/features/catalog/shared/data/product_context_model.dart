import '../domain/product_context.dart';
import 'product_rollup_model.dart';

abstract final class ProductContextModel {
  static ProductContext fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(String key) => (json[key] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    ProductContextDimension dimension(Map<String, dynamic> row) =>
        ProductContextDimension(
          id: row['id'] as int,
          name: row['name'] as String,
          count: row['variant_count'] as int,
          swatchHex: row['swatch_hex'] as String?,
        );
    final cost = json['cost_summary'];
    return ProductContext(
      id: json['id'] as int,
      name: json['name'] as String,
      modelCode: json['model_code'] as String?,
      status: json['status'] as String,
      activeCount: json['active_count'] as int,
      inactiveCount: json['inactive_count'] as int,
      primaryImage: json['primary_image'] as String?,
      colors: rows('colors').map(dimension),
      sizes: rows('sizes').map(dimension),
      variants: rows('variants').map(
        (row) => ProductContextVariant(
          id: row['id'] as int,
          sku: row['sku'] as String? ?? '',
          colorId: row['color_id'] as int?,
          sizeId: row['size_id'] as int?,
          active: row['is_active'] as bool,
        ),
      ),
      costUniform: cost is Map ? cost['uniform'] as bool? : null,
      rollups: List.unmodifiable([
        if (json['rollups'] is List)
          for (final row in rows('rollups')) ProductRollupModel.fromJson(row),
      ]),
      priceUniform: Map.unmodifiable({
        if (json['price_summaries'] is List)
          for (final row in rows('price_summaries'))
            if (row['price_list_id'] is int && row['uniform'] is bool)
              row['price_list_id'] as int: row['uniform'] as bool,
      }),
    );
  }
}
