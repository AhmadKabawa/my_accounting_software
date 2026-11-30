import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

void main() {
  group('ProductModel', () {
    test('maps nullable PostgREST relations without inventing values', () {
      final model = ProductModel.fromJson({
        'id': 12,
        'name': 'Summer set',
        'model_code': 'SUM-01',
        'status': 'draft',
        'brands': null,
        'product_types': {'name': 'Clothing'},
        'product_categories': [],
        'product_variants': [
          {'count': 4},
        ],
        'product_images': [],
      });
      expect(model.toEntity().id, 12);
      expect(model.brandName, isNull);
      expect(model.productTypeName, 'Clothing');
      expect(model.variantCount, 4);
      expect(model.primaryCategoryName, isNull);
      expect(model.primaryImageUrl, isNull);
      expect(model.status, ProductStatus.draft);
    });
    test('rejects unknown status instead of silently mapping it', () {
      expect(
        () =>
            ProductModel.fromJson({'id': 1, 'name': 'x', 'status': 'disabled'}),
        throwsFormatException,
      );
    });
  });
}
