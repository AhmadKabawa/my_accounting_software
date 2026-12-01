import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';

void main() {
  group('ProductDefinitionSaveResultModel', () {
    test('maps the DEV-03 RPC response including temporary color ids', () {
      final model = ProductDefinitionSaveResultModel.fromJson({
        'product_id': 7,
        'updated_at': '2026-12-01T10:30:00.123Z',
        'color_id_map': {'new-blue': 91},
        'applied': ['header', 'colors'],
      });

      expect(model.toEntity().productId, 7);
      expect(model.updatedAt, DateTime.utc(2026, 12, 1, 10, 30, 0, 123));
      expect(model.colorIdMap, {'new-blue': 91});
      expect(model.appliedSections, ['header', 'colors']);
    });

    test('rejects an incomplete RPC response', () {
      expect(
        () => ProductDefinitionSaveResultModel.fromJson({'product_id': 7}),
        throwsFormatException,
      );
    });
  });
}
