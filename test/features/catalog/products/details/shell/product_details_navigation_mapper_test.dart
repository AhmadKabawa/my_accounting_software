import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';

void main() {
  group('identity navigation order', () {
    test('basic, category, description, attributes, and product type stay ordered', () {
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-1'),
        ),
        ProductStageGroup.identity,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-2'),
        ),
        ProductStageGroup.classification,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.descriptive,
          ),
        ),
        ProductStageGroup.description,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.attributes,
          ),
        ),
        ProductStageGroup.attributes,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-7'),
        ),
        ProductStageGroup.productType,
      );
    });
  });
}
