import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

abstract final class SalesUnitsVariantLabels {
  static Map<String, String> colors(ProductDetailsScope scope) {
    final slice = scope.latestPreviewSlice<ColorsPreviewSlice>();
    if (slice == null) return const {};
    final result = <String, String>{};
    for (final color in slice.values) {
      final name = color['name'];
      if (name is! String || name.trim().isEmpty) continue;
      final rawKey = color['key'];
      final id = _asInt(color['id']);
      final tempId = color['temp_id'];
      final key = rawKey is String
          ? rawKey
          : id != null
              ? 'id:$id'
              : tempId is String
                  ? 'temp:$tempId'
                  : null;
      if (key != null) result[key] = name;
    }
    return Map.unmodifiable(result);
  }

  static Map<int, String> sizes(ProductDetailsScope scope) {
    final slice = scope.latestPreviewSlice<SizesPreviewSlice>();
    if (slice == null) return const {};
    final result = <int, String>{};
    for (final size in slice.values) {
      final id = _asInt(size['size_id']);
      final name = size['name'];
      if (id != null && name is String && name.trim().isNotEmpty) {
        result[id] = name;
      }
    }
    return Map.unmodifiable(result);
  }

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}
