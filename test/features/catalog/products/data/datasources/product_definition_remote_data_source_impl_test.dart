import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model_code_suggestion_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import '../../../support/fake_catalog_api_client.dart';

void main() {
  test('requests a non-reserving server model code suggestion', () async {
    final api = FakeCatalogApiClient()
      ..writeRow = {'model_code': 'VAUDE-00001'};

    final result = await ProductDefinitionRemoteDataSourceImpl(
      api,
    ).suggestModelCode(7);

    expect(result, isA<ApiSuccess<ProductModelCodeSuggestionModel>>());
    expect(api.requests, hasLength(1));
    expect(api.lastRequest.method, 'POST');
    expect(api.lastRequest.path, '/rest/v1/rpc/suggest_product_model_code');
    expect(api.lastRequest.body, {'p_brand_id': 7});
    expect(
      (result as ApiSuccess<ProductModelCodeSuggestionModel>).data.modelCode,
      'VAUDE-00001',
    );
  });

  test(
    'posts the B-57 full-save RPC arguments and parses all result maps',
    () async {
      final api = FakeCatalogApiClient()
        ..writeRow = {
          'product_id': 7,
          'updated_at': '2026-12-01T10:30:00.123Z',
          'color_id_map': {'new-blue': 91},
          'variant_id_map': {'new-variant': 92},
          'barcode_id_map': {'new-barcode': 93},
          'generated_barcode_map': {'new-barcode': '2999999999991'},
          'product_image_id_map': {'new-product-image': 94},
          'color_image_id_map': {'new-color-image': 95},
          'storage_cleanup_paths': ['products/7/old-image.jpg'],
          'applied': [
            'header',
            'colors',
            'variants',
            'barcodes',
            'product_images',
            'color_images',
          ],
        };
      final command = ProductDefinitionSaveCommand(
        productId: 7,
        expectedUpdatedAt: DateTime.utc(2026, 12, 1, 10, 30, 0, 123),
        payload: {
          'header': {'name': 'Winter jacket'},
          'colors': [
            {'temp_id': 'new-blue', 'name': 'Blue', 'sort_order': 0},
          ],
          'variants': [
            {'temp_id': 'new-variant', 'sku': 'SKU-1'},
          ],
          'barcodes': [
            {
              'temp_id': 'new-barcode',
              'variant_temp_id': 'new-variant',
              'generate_internal': true,
              'source': 'internal',
            },
          ],
          'product_images': [
            {
              'temp_id': 'new-product-image',
              'path': 'products/7/new-image.jpg',
            },
          ],
          'color_images': [
            {
              'temp_id': 'new-color-image',
              'product_color_temp_id': 'new-color',
              'path': 'colors/91/new-image.jpg',
            },
          ],
        },
      );

      final result = await ProductDefinitionRemoteDataSourceImpl(
        api,
      ).save(command);

      expect(result, isA<ApiSuccess<ProductDefinitionSaveResultModel>>());
      expect(api.requests, hasLength(1));
      expect(api.lastRequest.method, 'POST');
      expect(api.lastRequest.path, '/rest/v1/rpc/save_product_definition_full');
      expect(api.lastRequest.body, {
        'p_product_id': 7,
        'p_expected_updated_at': '2026-12-01T10:30:00.123Z',
        'p_payload': {
          'header': {'name': 'Winter jacket'},
          'colors': [
            {'temp_id': 'new-blue', 'name': 'Blue', 'sort_order': 0},
          ],
          'variants': [
            {'temp_id': 'new-variant', 'sku': 'SKU-1'},
          ],
          'barcodes': [
            {
              'temp_id': 'new-barcode',
              'variant_temp_id': 'new-variant',
              'generate_internal': true,
              'source': 'internal',
            },
          ],
          'product_images': [
            {
              'temp_id': 'new-product-image',
              'path': 'products/7/new-image.jpg',
            },
          ],
          'color_images': [
            {
              'temp_id': 'new-color-image',
              'product_color_temp_id': 'new-color',
              'path': 'colors/91/new-image.jpg',
            },
          ],
        },
      });
      final data =
          (result as ApiSuccess<ProductDefinitionSaveResultModel>).data;
      expect(data.productId, 7);
      expect(data.colorIdMap, {'new-blue': 91});
      expect(data.variantIdMap, {'new-variant': 92});
      expect(data.barcodeIdMap, {'new-barcode': 93});
      expect(data.generatedBarcodeMap, {'new-barcode': '2999999999991'});
      expect(data.productImageIdMap, {'new-product-image': 94});
      expect(data.colorImageIdMap, {'new-color-image': 95});
      expect(data.storageCleanupPaths, ['products/7/old-image.jpg']);
    },
  );
}
