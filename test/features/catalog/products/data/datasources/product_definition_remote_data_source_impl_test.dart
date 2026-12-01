import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test('posts the DEV-03 RPC arguments and parses its result', () async {
    final api = FakeCatalogApiClient()
      ..writeRow = {
        'product_id': 7,
        'updated_at': '2026-12-01T10:30:00.123Z',
        'color_id_map': {'new-blue': 91},
        'applied': ['header', 'colors'],
      };
    final command = ProductDefinitionSaveCommand(
      productId: 7,
      expectedUpdatedAt: DateTime.utc(2026, 12, 1, 10, 30, 0, 123),
      payload: {
        'header': {'name': 'Winter jacket'},
        'colors': [
          {'temp_id': 'new-blue', 'name': 'Blue', 'sort_order': 0},
        ],
      },
    );

    final result = await ProductDefinitionRemoteDataSourceImpl(
      api,
    ).save(command);

    expect(result, isA<ApiSuccess<ProductDefinitionSaveResultModel>>());
    expect(api.requests, hasLength(1));
    expect(api.lastRequest.method, 'POST');
    expect(
      api.lastRequest.path,
      '/rest/v1/rpc/save_product_definition',
    );
    expect(api.lastRequest.body, {
      'p_product_id': 7,
      'p_expected_updated_at': '2026-12-01T10:30:00.123Z',
      'p_payload': {
        'header': {'name': 'Winter jacket'},
        'colors': [
          {'temp_id': 'new-blue', 'name': 'Blue', 'sort_order': 0},
        ],
      },
    });
    final data = (result as ApiSuccess<ProductDefinitionSaveResultModel>).data;
    expect(data.productId, 7);
    expect(data.colorIdMap, {'new-blue': 91});
  });
}
