import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../../domain/entities/product_color.dart';
import '../../domain/repositories/product_color_repository.dart';

abstract interface class ProductColorRemoteDataSource {
  Future<ApiResult<List<ProductColor>>> getProductColors(int productId);
  Future<ApiResult<List<ProductColorReference>>> getActiveReferenceColors();
  Future<ApiResult<Set<int>>> getColorIdsUsedByVariants(int productId);
}

class ProductColorRemoteDataSourceImpl implements ProductColorRemoteDataSource {
  const ProductColorRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;

  @override
  Future<ApiResult<List<ProductColor>>> getProductColors(
    int productId,
  ) => _apiClient.get<List<ProductColor>>(
    AppEndpoint('/rest/v1/product_colors'),
    queryParameters: {
      'select':
          'id,name,sort_order,product_color_components(id,color_id,part_name,percentage,is_primary,sort_order,colors(id,name,code,hex_code,is_active))',
      'product_id': 'eq.$productId',
      'order': 'sort_order.asc,id.asc',
      'product_color_components.order': 'sort_order.asc,id.asc',
    },
    fromJsonList: (rows) => rows.map(_parseProductColor).toList(),
  );

  @override
  Future<ApiResult<List<ProductColorReference>>> getActiveReferenceColors() =>
      _apiClient.get<List<ProductColorReference>>(
        AppEndpoint('/rest/v1/colors'),
        queryParameters: {
          'select': 'id,name,code,hex_code,is_active,sort_order',
          'is_active': 'eq.true',
          'order': 'sort_order.asc,name.asc,id.asc',
        },
        fromJsonList: (rows) => rows.map(_parseReferenceColor).toList(),
      );

  @override
  Future<ApiResult<Set<int>>> getColorIdsUsedByVariants(int productId) =>
      _apiClient.get<Set<int>>(
        AppEndpoint('/rest/v1/product_variants'),
        queryParameters: {
          'select': 'product_color_id',
          'product_id': 'eq.$productId',
          'product_color_id': 'not.is.null',
        },
        fromJsonList: (rows) => rows
            .map((row) => _asInt(_asMap(row)['product_color_id']))
            .whereType<int>()
            .toSet(),
      );

  ProductColor _parseProductColor(Object? value) {
    final row = _asMap(value);
    final rawComponents = row['product_color_components'];
    if (rawComponents is! List) {
      throw const FormatException('Invalid product color components');
    }
    final grouped = <String, List<ProductColorComponent>>{};
    final partNames = <String, String?>{};
    for (final item in rawComponents) {
      final component = _asMap(item);
      final reference = _asMap(component['colors']);
      final colorId = _asInt(component['color_id']);
      if (colorId == null) {
        throw const FormatException('Invalid reference color ID');
      }
      final partName = component['part_name'] as String?;
      final groupKey = partName ?? '';
      grouped.putIfAbsent(groupKey, () => []);
      partNames[groupKey] = partName;
      grouped[groupKey]!.add(
        ProductColorComponent(
          colorId: colorId,
          colorName: reference['name'] is String
              ? reference['name'] as String
              : '',
          percentage: _asInt(component['percentage']) ?? 0,
          isPrimary: component['is_primary'] == true,
          sortOrder: _asInt(component['sort_order']) ?? 0,
          isActive: reference['is_active'] == true,
          hex: reference['hex_code'] as String?,
          code: reference['code'] as String?,
          persistedColorId: colorId,
        ),
      );
    }
    final parts = grouped.entries
        .map(
          (entry) => ProductColorPart(
            partName: partNames[entry.key],
            components: List.unmodifiable(entry.value),
          ),
        )
        .toList(growable: false);
    final id = _asInt(row['id']);
    final name = row['name'];
    if (id == null || name is! String) {
      throw const FormatException('Invalid product color row');
    }
    return ProductColor(
      id: id,
      name: name,
      sortOrder: _asInt(row['sort_order']) ?? 0,
      parts: List.unmodifiable(parts),
    );
  }

  ProductColorReference _parseReferenceColor(Object? value) {
    final row = _asMap(value);
    final id = _asInt(row['id']);
    final name = row['name'];
    if (id == null || name is! String) {
      throw const FormatException('Invalid reference color row');
    }
    return ProductColorReference(
      id: id,
      name: name,
      code: row['code'] as String?,
      hex: row['hex_code'] as String?,
      isActive: row['is_active'] == true,
      sortOrder: _asInt(row['sort_order']) ?? 0,
    );
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is! Map<Object?, Object?>) {
      throw const FormatException('Invalid color response row');
    }
    final result = <String, Object?>{};
    for (final entry in value.entries) {
      final key = entry.key;
      if (key is! String) {
        throw const FormatException('Invalid color response key');
      }
      result[key] = entry.value;
    }
    return result;
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.round()) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}
