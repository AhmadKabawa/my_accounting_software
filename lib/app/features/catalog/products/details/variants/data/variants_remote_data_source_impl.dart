import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_variant_record.dart';
import '../domain/variant_unit_record.dart';
import '../domain/variant_options_record.dart';
import 'variants_remote_data_source.dart';
import 'variants_endpoints.dart';

class VariantsRemoteDataSourceImpl implements VariantsRemoteDataSource {
  const VariantsRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  @override
  Future<ApiResult<List<ProductVariantRecord>>> load(int productId) async {
    final variantsResult = await _api.get<List<ProductVariantRecord>>(
      VariantsEndpoints.productVariants,
      queryParameters: {
        'select':
            'id,product_color_id,size_id,unit_id,variant_name,variant_name_source,sku,is_active,is_default',
        'product_id': 'eq.$productId',
        'order': 'id.asc',
      },
      fromJsonList: (rows) => rows.map(_parse).toList(growable: false),
      requiresAuth: true,
    );
    if (variantsResult is ApiFailure<List<ProductVariantRecord>>) {
      return variantsResult;
    }

    final records =
        (variantsResult as ApiSuccess<List<ProductVariantRecord>>).data;
    final usageResult = await _api.post<Map<int, bool>>(
      VariantsEndpoints.usageStatus,
      data: {'p_product_id': productId},
      fromJsonList: (rows) {
        final result = <int, bool>{};
        for (final row in rows) {
          final usage = _asMap(row);
          final id = _asInt(usage['variant_id']);
          final isProtected = usage['is_protected'];
          if (id == null || isProtected is! bool) {
            throw const FormatException('Invalid variant usage status row');
          }
          result[id] = isProtected;
        }
        return result;
      },
      requiresAuth: true,
    );

    if (usageResult is ApiFailure<Map<int, bool>>) {
      // Missing permission or unavailable usage status must never unlock
      // deactivation; saved variants remain protected by default.
      return ApiSuccess(
        records
            .map((record) => _withProtection(record, true))
            .toList(growable: false),
      );
    }

    final usage = (usageResult as ApiSuccess<Map<int, bool>>).data;
    return ApiSuccess(
      records
          .map((record) => _withProtection(record, usage[record.id] ?? true))
          .toList(growable: false),
    );
  }

  ProductVariantRecord _withProtection(
    ProductVariantRecord record,
    bool isProtected,
  ) => ProductVariantRecord(
    id: record.id,
    productColorId: record.productColorId,
    sizeId: record.sizeId,
    unitId: record.unitId,
    variantName: record.variantName,
    variantNameSource: record.variantNameSource,
    sku: record.sku,
    isActive: record.isActive,
    isDefault: record.isDefault,
    isProtected: isProtected,
  );

  @override
  Future<ApiResult<List<String>>> reserveVariantSkus(List<String> baseSkus) {
    final values = baseSkus
        .map((sku) => sku.trim())
        .where((sku) => sku.isNotEmpty)
        .toList(growable: false);
    if (values.isEmpty) return Future.value(const ApiSuccess([]));
    return _api.post<List<String>>(
      VariantsEndpoints.reserveVariantSkus,
      data: {'p_base_skus': values},
      fromJsonList: (rows) => rows
          .map((row) {
            final reservation = _asMap(row);
            final sku = reservation['reserved_sku'];
            if (sku is! String || sku.trim().isEmpty) {
              throw const FormatException(
                'Invalid variant SKU reservation row',
              );
            }
            return sku;
          })
          .toList(growable: false),
      requiresAuth: true,
    );
  }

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

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
  ) => _api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: query,
    fromJsonList: (rows) =>
        rows.map((row) => _asMap(row)).toList(growable: false),
    requiresAuth: true,
  );

  ApiFailure<T>? _failure<T, R>(ApiResult<R> result) => result.when(
    success: (_) => null,
    failure: (exception) => ApiFailure<T>(exception),
  );

  @override
  Future<ApiResult<VariantOptionsRecord>> loadOptions(int productId) async {
    final productResult = await _rows(VariantsEndpoints.products, {
      'select': 'model_code,product_type_id',
      'id': 'eq.$productId',
      'limit': '1',
    });
    final productFailure =
        _failure<VariantOptionsRecord, List<Map<String, dynamic>>>(
          productResult,
        );
    if (productFailure != null) return productFailure;
    final productRows =
        (productResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final modelCode = productRows.isEmpty
        ? ''
        : productRows.first['model_code']?.toString() ?? '';
    final productTypeId = productRows.isEmpty
        ? null
        : _asInt(productRows.first['product_type_id']);

    var requiresVariantOptionValues = false;
    if (productTypeId != null) {
      final optionSetsResult =
          await _rows(VariantsEndpoints.productTypeOptionSets, {
            'select': 'option_set_id',
            'product_type_id': 'eq.$productTypeId',
            'is_required': 'eq.true',
            'limit': '1',
          });
      final optionSetsFailure =
          _failure<VariantOptionsRecord, List<Map<String, dynamic>>>(
            optionSetsResult,
          );
      if (optionSetsFailure != null) return optionSetsFailure;
      requiresVariantOptionValues =
          (optionSetsResult as ApiSuccess<List<Map<String, dynamic>>>)
              .data
              .isNotEmpty;
    }

    final colorsResult = await _rows(VariantsEndpoints.productColors, {
      'select':
          'id,name,product_color_components(color_id,part_name,percentage,sort_order,colors(code,is_active))',
      'product_id': 'eq.$productId',
      'order': 'sort_order.asc,id.asc',
      'product_color_components.order': 'sort_order.asc,id.asc',
    });
    final colorsFailure =
        _failure<VariantOptionsRecord, List<Map<String, dynamic>>>(
          colorsResult,
        );
    if (colorsFailure != null) return colorsFailure;
    final colors = <VariantColorRecord>[];
    for (final row
        in (colorsResult as ApiSuccess<List<Map<String, dynamic>>>).data) {
      final id = _asInt(row['id']);
      final name = row['name'];
      if (id == null || name is! String) continue;
      final rawComponents = row['product_color_components'];
      final components = <({String code, num percentage, int order})>[];
      if (rawComponents is List) {
        for (final item in rawComponents) {
          final component = _asMap(item);
          final reference = _asMap(component['colors']);
          final code = reference['code'];
          if (code is! String || code.trim().isEmpty) continue;
          components.add((
            code: code,
            percentage: _asNum(component['percentage']),
            order: _asInt(component['sort_order']) ?? 0,
          ));
        }
      }
      components.sort((left, right) {
        final percentage = right.percentage.compareTo(left.percentage);
        return percentage != 0 ? percentage : left.order.compareTo(right.order);
      });
      colors.add(
        VariantColorRecord(
          id: id,
          name: name,
          skuCode: components.isEmpty
              ? null
              : components.take(3).map((component) => component.code).join('*'),
        ),
      );
    }

    final sizesResult = await _rows(VariantsEndpoints.productSizes, {
      'select': 'size_id,sort_order,sizes(id,name,code,sort_order)',
      'product_id': 'eq.$productId',
      'order': 'sort_order.asc,size_id.asc',
    });
    final sizesFailure =
        _failure<VariantOptionsRecord, List<Map<String, dynamic>>>(sizesResult);
    if (sizesFailure != null) return sizesFailure;
    final sizes = <VariantSizeRecord>[];
    for (final row
        in (sizesResult as ApiSuccess<List<Map<String, dynamic>>>).data) {
      final size = _asMap(row['sizes']);
      final id = _asInt(row['size_id']) ?? _asInt(size['id']);
      final name = size['name'];
      if (id == null || name is! String) continue;
      sizes.add(
        VariantSizeRecord(
          id: id,
          name: name,
          code: size['code'] is String ? size['code'] as String : null,
          sortOrder:
              _asInt(row['sort_order']) ?? _asInt(size['sort_order']) ?? 0,
        ),
      );
    }

    return ApiSuccess(
      VariantOptionsRecord(
        modelCode: modelCode,
        productTypeId: productTypeId,
        requiresVariantOptionValues: requiresVariantOptionValues,
        colors: colors,
        sizes: sizes,
      ),
    );
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is! Map<Object?, Object?>) return const {};
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key is String) result[entry.key as String] = entry.value;
    }
    return result;
  }

  VariantUnitRecord _parseUnit(Object? value) {
    if (value is! Map<Object?, Object?>)
      throw const FormatException('Invalid unit row');
    final id = _asInt(value['id']);
    final name = value['name'];
    if (id == null || name is! String)
      throw const FormatException('Unit is missing id or name');
    final symbol = value['symbol'];
    return VariantUnitRecord(
      id: id,
      name: name,
      symbol: symbol is String ? symbol : '',
    );
  }

  ProductVariantRecord _parse(Object? value) {
    if (value is! Map<Object?, Object?>)
      throw const FormatException('Invalid product variant row');
    final row = <String, Object?>{};
    for (final entry in value.entries) {
      if (entry.key is! String)
        throw const FormatException('Invalid product variant key');
      row[entry.key as String] = entry.value;
    }
    final id = _asInt(row['id']);
    final sku = row['sku'];
    if (id == null || sku is! String)
      throw const FormatException('Product variant is missing id or SKU');
    return ProductVariantRecord(
      id: id,
      productColorId: _asInt(row['product_color_id']),
      sizeId: _asInt(row['size_id']),
      unitId: _asInt(row['unit_id']),
      variantName: row['variant_name'] as String?,
      variantNameSource: row['variant_name_source'] is String
          ? row['variant_name_source'] as String
          : 'legacy',
      sku: sku,
      isActive: row['is_active'] is bool ? row['is_active'] as bool : true,
      isDefault: row['is_default'] == true,
    );
  }

  num _asNum(Object? value) =>
      value is num ? value : num.tryParse(value?.toString() ?? '') ?? 0;

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
