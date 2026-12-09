import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../domain/product_variant_record.dart';
import '../domain/variant_unit_record.dart';
import 'variants_remote_data_source.dart';
import 'variants_endpoints.dart';

class VariantsRemoteDataSourceImpl implements VariantsRemoteDataSource {
  const VariantsRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  @override
  Future<ApiResult<List<ProductVariantRecord>>> load(int productId) =>
      _api.get<List<ProductVariantRecord>>(
        VariantsEndpoints.productVariants,
        queryParameters: {
          'select': 'id,product_color_id,size_id,unit_id,variant_name,sku,is_active,is_default',
          'product_id': 'eq.$productId',
          'order': 'id.asc',
        },
        fromJsonList: (rows) => rows.map(_parse).toList(growable: false),
        requiresAuth: true,
      );

  @override
  Future<ApiResult<List<VariantUnitRecord>>> loadUnits() =>
      _api.get<List<VariantUnitRecord>>(
        VariantsEndpoints.units,
        queryParameters: {
          'select': 'id,name,symbol',
          'is_active': 'eq.true',
          'order': 'name.asc',
        },
        fromJsonList: (rows) => rows.map(_parseUnit).toList(growable: false),
        requiresAuth: true,
      );

  VariantUnitRecord _parseUnit(Object? value) {
    if (value is! Map<Object?, Object?>) throw const FormatException('Invalid unit row');
    final id = _asInt(value['id']);
    final name = value['name'];
    if (id == null || name is! String) throw const FormatException('Unit is missing id or name');
    final symbol = value['symbol'];
    return VariantUnitRecord(id: id, name: name, symbol: symbol is String ? symbol : '');
  }

  ProductVariantRecord _parse(Object? value) {
    if (value is! Map<Object?, Object?>) throw const FormatException('Invalid product variant row');
    final row = <String, Object?>{};
    for (final entry in value.entries) {
      if (entry.key is! String) throw const FormatException('Invalid product variant key');
      row[entry.key as String] = entry.value;
    }
    final id = _asInt(row['id']);
    final sku = row['sku'];
    if (id == null || sku is! String) throw const FormatException('Product variant is missing id or SKU');
    return ProductVariantRecord(
      id: id,
      productColorId: _asInt(row['product_color_id']),
      sizeId: _asInt(row['size_id']),
      unitId: _asInt(row['unit_id']),
      variantName: row['variant_name'] as String?,
      sku: sku,
      isActive: row['is_active'] is bool ? row['is_active'] as bool : true,
      isDefault: row['is_default'] == true,
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
