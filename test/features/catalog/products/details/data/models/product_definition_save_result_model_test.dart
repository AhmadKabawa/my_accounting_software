import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';

void main() {
  group('ProductDefinitionSaveResultModel', () {
    test(
      'maps the B-57 response including every temporary-id map and cleanup paths',
      () {
        final model = ProductDefinitionSaveResultModel.fromJson({
          'product_id': 7,
          'updated_at': '2026-12-01T10:30:00.123Z',
          'model_code': 'VAUDE-00001',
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
        });

        expect(model.toEntity().productId, 7);
        expect(model.modelCode, 'VAUDE-00001');
        expect(model.toEntity().modelCode, 'VAUDE-00001');
        expect(model.updatedAt, DateTime.utc(2026, 12, 1, 10, 30, 0, 123));
        expect(model.colorIdMap, {'new-blue': 91});
        expect(model.variantIdMap, {'new-variant': 92});
        expect(model.barcodeIdMap, {'new-barcode': 93});
        expect(model.generatedBarcodeMap, {'new-barcode': '2999999999991'});
        expect(model.productImageIdMap, {'new-product-image': 94});
        expect(model.colorImageIdMap, {'new-color-image': 95});
        expect(model.storageCleanupPaths, ['products/7/old-image.jpg']);
        expect(model.appliedSections, [
          'header',
          'colors',
          'variants',
          'barcodes',
          'product_images',
          'color_images',
        ]);
      },
    );

    test('rejects an incomplete RPC response', () {
      expect(
        () => ProductDefinitionSaveResultModel.fromJson({
          'product_id': 7,
          'updated_at': '2026-12-01T10:30:00.123Z',
        }),
        throwsFormatException,
      );
    });
  });
}
