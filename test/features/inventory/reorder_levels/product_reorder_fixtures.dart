import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

class ProductReorderTestApi extends Mock implements IApiClient {
  final reads = <Map<String, dynamic>>[];
  final writes = <Map<String, dynamic>>[];
  int version = 1;
  int revision = 4;
  bool mixed = false;
  ApiException? loadFailure;
  ApiException? saveFailure;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth = true,
  }) async {
    expect(requiresAuth, isTrue);
    final params = data as Map<String, dynamic>;
    if (path.path == '/rest/v1/rpc/get_product_reorder_policy') {
      final query = params['p_query'] as Map<String, dynamic>;
      reads.add(query);
      expect(query['product_id'], 1);
      if (loadFailure case final failure?) return ApiFailure(failure);
      return ApiSuccess(fromJson!(_policy(query['warehouse_id'] as int?)));
    }
    expect(path.path, '/rest/v1/rpc/save_product_reorder_policy');
    writes.add(Map<String, dynamic>.from(params['p_request'] as Map));
    if (saveFailure case final failure?) return ApiFailure(failure);
    return ApiSuccess(
      fromJson!({
        'version': 1,
        'product_id': 1,
        'affected_warehouse_count': 2,
        'affected_variant_count': 1,
        'preserved_override_count': 3,
        'skipped': [
          {'warehouse_id': 3, 'reason': 'DAMAGED'},
        ],
      }),
    );
  }

  Map<String, dynamic> _policy(int? warehouse) => {
    'version': version,
    'product_id': 1,
    'mixed_units': mixed,
    'unit_id': mixed ? null : 7,
    'warehouses': [
      _warehouse(2, 'Main distribution warehouse', 'GENERAL', true, revision),
      _warehouse(3, 'Damaged', 'DAMAGED', true, 4),
      _warehouse(8, 'Central distribution warehouse', 'CENTRAL', true, 9),
      _warehouse(9, 'Read-only warehouse', 'GENERAL', false, 10),
    ],
    'policy': warehouse == null
        ? null
        : {
            'warehouse_id': warehouse,
            'revision': warehouse == 2 ? revision : 9,
            'default': {
              'min_quantity': '0',
              'reorder_quantity': null,
              'unit_id': 7,
            },
            'variants': [
              {
                'variant_id': 4,
                'sku': 'P-WIDE-0123',
                'variant_name':
                    'Variant with a long color and size description',
                'unit_name': 'Piece',
                'source': 'default',
                'min_quantity': '0',
              },
              {
                'variant_id': 5,
                'sku': 'P-WIDE-0146',
                'variant_name': 'Variant B',
                'unit_name': 'Piece',
                'source': 'override',
                'min_quantity': '1.1250',
                'reorder_quantity': '2',
              },
              {
                'variant_id': 6,
                'sku': 'P-WIDE-0196',
                'variant_name': 'Variant C',
                'unit_name': 'Box',
                'source': 'unit_mismatch',
                'min_quantity': null,
              },
            ],
          },
  };

  Map<String, dynamic> _warehouse(
    int id,
    String name,
    String type,
    bool canWrite,
    int revision,
  ) => {
    'id': id,
    'name': name,
    'warehouse_type': type,
    'can_write': canWrite,
    'revision': revision,
  };
}
