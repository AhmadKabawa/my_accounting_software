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

  static String? swatch(ProductDetailsScope scope, String? key) {
    if (key == null) return null;
    final slice = scope.latestPreviewSlice<ColorsPreviewSlice>();
    for (final color in slice?.values ?? const []) {
      if (color['key'] != key || color['is_composite'] == true) continue;
      final parts = color['parts'];
      if (parts is! List || parts.length != 1) return null;
      final part = parts.single;
      if (part is! Map) return null;
      final components = part['components'];
      if (components is! List || components.length != 1) return null;
      final component = components.single;
      return component is Map ? component['hex'] as String? : null;
    }
    return null;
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
