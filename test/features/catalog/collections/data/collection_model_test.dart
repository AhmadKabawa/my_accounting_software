import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/collections/data/models/collection_model.dart';

void main() {
  group('CollectionModel', () {
    test('maps image, dates and product usage count', () {
      final model = CollectionModel.fromJson({
        'id': 7,
        'name': 'Summer capsule',
        'code': 'SUM-CAP',
        'description': 'Seasonal range',
        'image': 'https://cdn.example.test/collections/summer.webp',
        'start_date': '2026-05-01',
        'end_date': '2026-08-31',
        'is_active': true,
        'product_collections': [
          {'count': 0},
        ],
      });
      final entity = model.toEntity();
      expect(entity.image, contains('/collections/'));
      expect(entity.startDate, DateTime(2026, 5, 1));
      expect(entity.endDate, DateTime(2026, 8, 31));
      expect(entity.description, 'Seasonal range');
      expect(entity.productCount, 0);
      expect(entity.canDelete, isTrue);
    });
    test('unknown or non-zero product usage blocks deletion', () {
      final used = CollectionModel.fromJson({
        'id': 8,
        'name': 'Used',
        'code': 'USED',
        'product_collections': [
          {'count': 3},
        ],
      }).toEntity();
      final unknown = CollectionModel.fromJson({
        'id': 9,
        'name': 'Unknown',
        'code': 'UNK',
      }).toEntity();
      expect(used.canDelete, isFalse);
      expect(unknown.canDelete, isFalse);
    });
  });
}
