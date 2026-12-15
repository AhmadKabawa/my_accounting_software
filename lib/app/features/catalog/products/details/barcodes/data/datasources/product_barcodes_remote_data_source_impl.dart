import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/barcode_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';

class ProductBarcodesRemoteDataSourceImpl
    implements ProductBarcodesRemoteDataSource {
  const ProductBarcodesRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
  ) => _api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: query,
    fromJsonList: (rows) => rows
        .map((row) => row as Map<String, dynamic>)
        .toList(growable: false),
    requiresAuth: true,
  );

  ApiFailure<T>? _failure<T, R>(ApiResult<R> result) => result.when(
    success: (_) => null,
    failure: (exception) => ApiFailure<T>(exception),
  );

  int? _asInt(Object? value) =>
      value is int ? value : int.tryParse('$value');

  @override
  Future<ApiResult<ProductBarcodesData>> load(int productId) async {
    if (productId <= 0) {
      return const ApiSuccess(
        ProductBarcodesData(variants: [], entries: []),
      );
    }
    final variantsResult = await _rows(
      ProductBarcodeEndpoints.variants,
      {
        'select':
            'variant_id,sku,is_active,product_color_id,color_name,size_id,size_name',
        'product_id': 'eq.$productId',
        'order': 'variant_id.asc',
      },
    );
    final variantsFailure =
        _failure<ProductBarcodesData, List<Map<String, dynamic>>>(
          variantsResult,
        );
    if (variantsFailure != null) return variantsFailure;
    final variants = <ProductBarcodeVariant>[
      for (final row
          in (variantsResult as ApiSuccess<List<Map<String, dynamic>>>).data)
        if ((_asInt(row['variant_id']) ?? 0) > 0)
          ProductBarcodeVariant(
            id: _asInt(row['variant_id'])!,
            sku: '${row['sku'] ?? ''}',
            productColorId: _asInt(row['product_color_id']),
            colorName: row['color_name']?.toString(),
            sizeId: _asInt(row['size_id']),
            sizeName: row['size_name']?.toString(),
            isActive: row['is_active'] != false,
          ),
    ];
    if (variants.isEmpty) {
      return ApiSuccess(
        ProductBarcodesData(
          variants: List.unmodifiable(variants),
          entries: const [],
        ),
      );
    }

    final ids = variants.map((variant) => variant.id).toList(growable: false);
    final barcodeResult = await _rows(
      ProductBarcodeEndpoints.barcodes,
      {
        'select':
            'id,variant_id,barcode,barcode_type,source,is_primary,is_active',
        'variant_id': 'in.(${ids.join(',')})',
        'order': 'variant_id.asc,is_primary.desc,id.asc',
      },
    );
    final barcodeFailure =
        _failure<ProductBarcodesData, List<Map<String, dynamic>>>(
          barcodeResult,
        );
    if (barcodeFailure != null) return barcodeFailure;
    final entries = <ProductBarcodeEntry>[
      for (final row
          in (barcodeResult as ApiSuccess<List<Map<String, dynamic>>>).data)
        if ((_asInt(row['variant_id']) ?? 0) > 0)
          ProductBarcodeEntry(
            id: _asInt(row['id']),
            variantId: _asInt(row['variant_id'])!,
            barcode: '${row['barcode'] ?? ''}',
            barcodeType: '${row['barcode_type'] ?? 'CODE128'}',
            source: '${row['source'] ?? 'factory'}',
            isPrimary: row['is_primary'] == true,
            isActive: row['is_active'] == true,
          ),
    ];
    return ApiSuccess(
      ProductBarcodesData(
        variants: List.unmodifiable(variants),
        entries: List.unmodifiable(entries),
      ),
    );
  }
  @override
  Future<ApiResult<BarcodeOwner?>> findOwner(String barcode) async {
    final normalized = barcode.trim();
    if (normalized.isEmpty) return const ApiSuccess(null);
    final result = await findOwners([normalized]);
    return result.when(
      success: (owners) => ApiSuccess(owners[normalized]),
      failure: (exception) => ApiFailure(exception),
    );
  }

  @override
  Future<ApiResult<Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  ) async {
    final values = <String>[];
    final seen = <String>{};
    for (final raw in barcodes) {
      final value = raw.trim();
      if (value.isNotEmpty && seen.add(value)) values.add(value);
    }
    if (values.isEmpty) return const ApiSuccess({});

    return _api.post<Map<String, BarcodeOwner>>(
      ProductBarcodeEndpoints.ownerPreflight,
      data: {'p_barcodes': values},
      fromJsonList: (rows) {
        final owners = <String, BarcodeOwner>{};
        for (final row in rows) {
          final Map<String, dynamic> data;
          if (row is Map<String, dynamic>) {
            data = row;
          } else if (row is Map) {
            data = row.map((key, value) => MapEntry(key.toString(), value));
          } else {
            throw const FormatException('Invalid barcode owner row');
          }

          final barcodeId = _asInt(data['barcode_id']);
          final variantId = _asInt(data['variant_id']);
          final productId = _asInt(data['product_id']);
          final ownerBarcode = data['barcode'];
          final sku = data['sku'];
          if (barcodeId == null ||
              variantId == null ||
              productId == null ||
              ownerBarcode is! String ||
              sku is! String) {
            throw const FormatException('Barcode owner row is incomplete');
          }
          owners[ownerBarcode] = BarcodeOwner(
            barcodeId: barcodeId,
            variantId: variantId,
            productId: productId,
            sku: sku,
            isActive: data['is_active'] == true,
          );
        }
        return owners;
      },
      requiresAuth: true,
    );
  }


}
