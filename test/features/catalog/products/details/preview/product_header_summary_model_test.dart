import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/models/product_header_summary_model.dart';

void main() {
  test(
    'prefers the primary product image and retains the path for preview',
    () {
      final model = ProductHeaderSummaryModel.fromJson({
        'id': 7,
        'name': 'Aqua Suit',
        'model_code': 'AS-01',
        'status': 'draft',
        'updated_at': '2026-12-09T12:00:00Z',
        'brands': [
          {'name': 'VAUDE'},
        ],
        'product_variants': [
          {'count': 4},
        ],
        'product_images': [
          {
            'image_url': 'products/7/back.jpg',
            'is_primary': false,
            'sort_order': 0,
          },
          {
            'image_url': 'products/7/front.jpg',
            'is_primary': true,
            'sort_order': 3,
          },
        ],
      });

      expect(model.primaryImagePath, 'products/7/front.jpg');
      expect(model.primaryImageIsPrimary, isTrue);
      expect(model.toEntity().primaryImagePath, 'products/7/front.jpg');
      expect(model.toEntity().primaryImageIsPrimary, isTrue);
      expect(model.variantCount, 4);
    },
  );

  test('falls back to the first ordered image when no primary is marked', () {
    final model = ProductHeaderSummaryModel.fromJson({
      'id': 7,
      'name': 'Aqua Suit',
      'status': 'draft',
      'updated_at': '2026-12-09T12:00:00Z',
      'product_images': [
        {
          'image_url': 'products/7/detail.jpg',
          'is_primary': false,
          'sort_order': 2,
        },
        {
          'image_url': 'products/7/front.jpg',
          'is_primary': false,
          'sort_order': 0,
        },
      ],
    });

    expect(model.primaryImagePath, 'products/7/front.jpg');
    expect(model.primaryImageIsPrimary, isFalse);
  });
}
