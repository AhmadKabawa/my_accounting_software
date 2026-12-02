import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';

void main() {
  group('ProductDefinitionSaveCommand', () {
    final updatedAt = DateTime.utc(2026, 12, 1, 10, 30);

    test('accepts only sections supported by DEV-03', () {
      final command = ProductDefinitionSaveCommand(
        productId: 7,
        expectedUpdatedAt: updatedAt,
        payload: {
          'header': {
            'name': 'Winter jacket',
            'slug': 'vaude-winter-jacket-a1b2c3',
          },
          'colors': [
            {'temp_id': 'new-blue', 'name': 'Blue', 'sort_order': 0},
          ],
        },
      );

      expect(command.productId, 7);
      expect(command.payload.keys, containsAll(['header', 'colors']));
    });

    test('accepts all B-57 full-save sections', () {
      final command = ProductDefinitionSaveCommand(
        productId: 7,
        expectedUpdatedAt: updatedAt,
        payload: {
          'variants': [
            {'temp_id': 'variant-1', 'sku': 'SKU-1'},
          ],
          'barcodes': [
            {
              'temp_id': 'barcode-1',
              'variant_temp_id': 'variant-1',
              'generate_internal': true,
              'source': 'internal',
            },
          ],
          'product_images': [
            {'temp_id': 'product-image-1', 'path': 'products/7/image.jpg'},
          ],
          'color_images': const [],
        },
      );

      expect(
        command.payload.keys,
        containsAll(['variants', 'barcodes', 'product_images', 'color_images']),
      );
    });

    test(
      'rejects unknown top-level sections instead of silently dropping them',
      () {
        expect(
          () => ProductDefinitionSaveCommand(
            productId: 7,
            expectedUpdatedAt: updatedAt,
            payload: {'color': []},
          ),
          throwsArgumentError,
        );
      },
    );

    test('rejects backend-owned header fields', () {
      for (final field in ['status', 'variant_key']) {
        expect(
          () => ProductDefinitionSaveCommand(
            productId: 7,
            expectedUpdatedAt: updatedAt,
            payload: {
              'header': {field: 'published'},
            },
          ),
          throwsArgumentError,
        );
      }
    });

    test('rejects invalid product ids', () {
      expect(
        () => ProductDefinitionSaveCommand(
          productId: 0,
          expectedUpdatedAt: updatedAt,
          payload: const {},
        ),
        throwsArgumentError,
      );
    });
  });
}
