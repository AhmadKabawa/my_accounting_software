import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test('option-set definition rows are not loaded as attributes', () async {
    final api = _OptionSetDefinitionApi();
    final section = ProductAttributesSection(productId: 91, api: api);

    await section.load(4);

    expect(section.failed, isFalse);
    expect(section.definitions, hasLength(1));
    expect(section.definitions.single.id, 7);
    expect(section.definitions.single.name, 'Fabric');
  });
}

class _OptionSetDefinitionApi extends FakeCatalogApiClient {
  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    final rows = switch (path.toStringPath()) {
      '/rest/v1/v_product_type_attribute_defs' => [
        {
          'kind': 'attribute',
          'item_id': 7,
          'name': 'Fabric',
          'code': 'fabric',
          'data_type': 'text',
          'is_required': false,
        },
        {
          'kind': 'option_set',
          'item_id': 7,
          'name': 'Fabric choices',
          'code': 'fabric_choices',
          'data_type': 'text',
          'is_required': true,
          'option_set_id': 7,
        },
      ],
      '/rest/v1/v_product_attributes' => <Map<String, dynamic>>[],
      '/rest/v1/options' => <Map<String, dynamic>>[],
      _ => <Map<String, dynamic>>[],
    };
    if (fromJsonList != null) {
      return ApiSuccess<T>(fromJsonList(rows));
    }
    throw StateError('A list response parser is required.');
  }
}
