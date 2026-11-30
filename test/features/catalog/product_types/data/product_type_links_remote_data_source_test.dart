import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/datasources/product_type_links_remote_data_source_impl.dart';

void main() {
  late _DeleteApi api;
  late ProductTypeLinksRemoteDataSourceImpl remote;

  setUp(() {
    api = _DeleteApi();
    remote = ProductTypeLinksRemoteDataSourceImpl(api);
  });

  test(
    'bulk size-group deletion is scoped to link row ids and product type',
    () async {
      await remote.deleteSizeGroupLinks(12, [3, 4]);
      expect(api.deleteCalls, 1);
      expect(api.lastPath!.path, contains('product_type_size_groups'));
      expect(api.lastQuery, {'product_type_id': 'eq.12', 'id': 'in.(3,4)'});
    },
  );

  test('bulk attribute deletion targets attribute links only', () async {
    await remote.deleteAttributeLinks(12, [7, 8]);
    expect(api.deleteCalls, 1);
    expect(api.lastPath!.path, contains('product_type_attributes'));
    expect(api.lastQuery, {
      'product_type_id': 'eq.12',
      'attribute_id': 'in.(7,8)',
    });
  });

  test('bulk option-set deletion targets option-set links only', () async {
    await remote.deleteOptionSetLinks(12, [9, 10]);
    expect(api.deleteCalls, 1);
    expect(api.lastPath!.path, contains('product_type_option_sets'));
    expect(api.lastQuery, {
      'product_type_id': 'eq.12',
      'option_set_id': 'in.(9,10)',
    });
  });

  test('empty bulk deletion sends no request', () async {
    await remote.deleteAttributeLinks(12, []);
    expect(api.deleteCalls, 0);
  });
}

class _DeleteApi implements IApiClient {
  int deleteCalls = 0;
  AppEndpoint? lastPath;
  Map<String, dynamic>? lastQuery;

  @override
  Future<ApiResult<Unit>> delete(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    deleteCalls++;
    lastPath = path;
    lastQuery = queryParameters;
    return const ApiSuccess(unit);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
