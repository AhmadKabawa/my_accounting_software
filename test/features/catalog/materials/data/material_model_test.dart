import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/materials/data/models/material_model.dart';
import 'package:accounting_software/app/features/catalog/materials/domain/entity/material.dart';

void main() {
  group('MaterialModel', () {
    test('parses persisted columns and maps to entity', () {
      final model = MaterialModel.fromJson({
        'id': 7,
        'name': 'Cotton',
        'code': 'COT',
        'material_type': 'natural',
        'description': 'Natural fibre',
        'is_active': true,
        'product_materials': [
          {'count': 0},
        ],
      });
      expect(model.id, 7);
      expect(model.materialType, MaterialType.natural);
      expect(model.toEntity().name, 'Cotton');
      expect(model.toEntity().productCount, 0);
      expect(model.toEntity().canDelete, isTrue);
      expect(model.toJson()['material_type'], 'natural');
    });
    test('usage count blocks deletion and unknown count fails closed', () {
      final used = MaterialModel.fromJson({
        'id': 8,
        'name': 'Wool',
        'code': 'WOL',
        'product_materials': [
          {'count': 2},
        ],
      }).toEntity();
      final unknown = MaterialModel.fromJson({
        'id': 9,
        'name': 'Silk',
        'code': 'SIL',
      }).toEntity();
      expect(used.productCount, 2);
      expect(used.canDelete, isFalse);
      expect(unknown.productCount, isNull);
      expect(unknown.canDelete, isFalse);
    });
    test('parses known material type names and rejects unknown values', () {
      expect(MaterialType.tryParse('natural'), MaterialType.natural);
      expect(MaterialType.tryParse('synthetic'), MaterialType.synthetic);
      expect(MaterialType.tryParse('unknown'), isNull);
      expect(MaterialType.tryParse(null), isNull);
    });
    test('rejects invalid identifier', () {
      expect(
        () => MaterialModel.fromJson({
          'id': 'bad',
          'name': 'Cotton',
          'code': 'COT',
        }),
        throwsFormatException,
      );
    });
  });
}
