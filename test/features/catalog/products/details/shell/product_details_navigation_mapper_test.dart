import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';

void main() {
  group('identity navigation order', () {
    test('secondary navigation groups follow the required order', () {
      expect(ProductStageGroup.values, [
        ProductStageGroup.identity,
        ProductStageGroup.classification,
        ProductStageGroup.description,
        ProductStageGroup.attributes,
        ProductStageGroup.productType,
        ProductStageGroup.advanced,
      ]);
    });
    test('category validation issues navigate to the category block', () {
      final location = ProductDetailsNavigationMapper.locationForIssue(
        ProductSectionKey.categories,
      );
      expect(location.tab, ProductDetailsTab.basic);
      expect(location.anchor, 'block-01-2');
      expect(
        ProductDetailsNavigationMapper.groupFor(location),
        ProductStageGroup.classification,
      );
    });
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
