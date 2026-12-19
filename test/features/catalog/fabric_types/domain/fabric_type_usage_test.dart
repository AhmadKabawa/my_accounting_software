import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type.dart';

void main() {
  CatalogFabricType fabricType(int? productCount) => CatalogFabricType(
    id: 1,
    name: 'Cotton knit',
    code: 'CK',
    isActive: true,
    productCount: productCount,
  );

  test(
    'fabric type can be deleted only when usage count is known to be zero',
    () {
      expect(fabricType(0).canDelete, isTrue);
      expect(fabricType(1).canDelete, isFalse);
      expect(fabricType(null).canDelete, isFalse);
    },
  );
}
