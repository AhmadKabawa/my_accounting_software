import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season.dart';

void main() {
  CatalogSeason season(int? productCount) => CatalogSeason(
    id: 1,
    name: 'Summer',
    code: 'SUM',
    isActive: true,
    productCount: productCount,
  );

  test('season can be deleted only when usage count is known to be zero', () {
    expect(season(0).canDelete, isTrue);
    expect(season(1).canDelete, isFalse);
    expect(season(null).canDelete, isFalse);
  });
}
