import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/product_types_list_config.dart';

ProductType _type({int? products = 0, int? sizeGroups = 0}) => ProductType(
  id: 1,
  name: 'Shoes',
  code: 'SHOE',
  sortOrder: 0,
  isActive: true,
  productCount: products,
  sizeGroupCount: sizeGroups,
  attributeCount: 0,
  optionSetCount: 0,
  careInstructionCount: 0,
);

void main() {
  test('delete reason is absent when usage is known to be empty', () {
    expect(productTypeDeleteDisabledReason(_type()), isNull);
  });

  test('delete reason identifies a type that is in use', () {
    expect(
      productTypeDeleteDisabledReason(_type(products: 1)),
      ProductTypeFailureKeys.inUse,
    );
  });

  test('delete reason identifies unknown usage', () {
    expect(
      productTypeDeleteDisabledReason(_type(sizeGroups: null)),
      ProductTypeFailureKeys.usageUnknown,
    );
  });
}
