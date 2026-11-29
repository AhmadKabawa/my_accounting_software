import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand.dart';

void main() {
  test(
    'hasProducts and canDelete fail closed for unknown references',
    () {
      const empty = Brand(
        id: 1,
        name: 'Empty',
        slug: 'empty',
        isActive: true,
        productCount: 0,
        discountTargetCount: 0,
      );
      const used = Brand(
        id: 2,
        name: 'Used',
        slug: 'used',
        isActive: true,
        productCount: 2,
      );
      const unknown = Brand(
        id: 3,
        name: 'Unknown',
        slug: 'unknown',
        isActive: true,
      );

      expect(empty.hasProducts, isFalse);
      expect(empty.canDelete, isTrue);

      const discountReferenceUnknown = Brand(
        id: 4,
        name: 'Pending check',
        slug: 'pending-check',
        isActive: true,
        productCount: 0,
      );
      const discountUsed = Brand(
        id: 5,
        name: 'Discount used',
        slug: 'discount-used',
        isActive: true,
        productCount: 0,
        discountTargetCount: 1,
      );
      expect(discountReferenceUnknown.canDelete, isFalse);
      expect(discountUsed.canDelete, isFalse);
      expect(used.hasProducts, isTrue);
      expect(used.canDelete, isFalse);
      expect(unknown.hasProducts, isFalse);
      expect(unknown.canDelete, isFalse);
    },
  );
}
