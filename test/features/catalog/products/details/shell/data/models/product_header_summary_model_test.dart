import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/models/product_header_summary_model.dart';

void main() {
  group('ProductHeaderSummaryModel', () {
    test('maps nested brand and variant count from PostgREST relations', () {
      final model = ProductHeaderSummaryModel.fromJson({
        'id': 42,
        'name': 'Everyday Shirt',
        'model_code': 'SH-042',
        'status': 'draft',
        'brands': [
          {'name': 'Northwind'},
        ],
        'product_variants': [
          {'count': 6},
        ],
        'updated_at': '2026-12-01T10:20:30.000Z',
      });

      final entity = model.toEntity();
      expect(entity.id, 42);
      expect(entity.name, 'Everyday Shirt');
      expect(entity.modelCode, 'SH-042');
      expect(entity.status, 'draft');
      expect(entity.brandName, 'Northwind');
      expect(entity.variantCount, 6);
      expect(entity.updatedAt, DateTime.utc(2026, 12, 1, 10, 20, 30));
    });

    test('supports object-shaped relations and missing optional values', () {
      final model = ProductHeaderSummaryModel.fromJson({
        'id': '9',
        'name': 'Sample',
        'status': 'published',
        'brands': {'name': 'Contoso'},
        'product_variants': {'count': '3'},
        'updated_at': '2026-12-02T00:00:00Z',
      });

      expect(model.brandName, 'Contoso');
      expect(model.variantCount, 3);
      expect(model.modelCode, isNull);
    });

    test('rejects a response without a usable updated_at baseline', () {
      expect(
        () => ProductHeaderSummaryModel.fromJson({
          'id': 1,
          'name': 'Sample',
          'status': 'draft',
        }),
        throwsFormatException,
      );
    });
  });
}
