import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_navigation_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

List<ProductBlockSpec> _blocks() => [
  _block('block-01-1', ProductStageGroup.identity, order: 10),
  _block(
    'block-01-2',
    ProductStageGroup.classification,
    order: 20,
    tab: ProductDetailsTab.classification,
  ),
  _block(
    'block-01-3',
    ProductStageGroup.description,
    order: 30,
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.descriptive,
  ),
  _block(
    'block-01-4',
    ProductStageGroup.attributes,
    order: 55,
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.attributes,
  ),
  _block(
    'block-01-5',
    ProductStageGroup.attributes,
    order: 50,
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.attributes,
  ),
  _block('block-01-6', ProductStageGroup.identity, order: 90),
  _block('block-01-7', ProductStageGroup.identity, order: 5),
];

ProductBlockSpec _block(
  String id,
  ProductStageGroup group, {
  required int order,
  ProductDetailsTab tab = ProductDetailsTab.basic,
  ProductDetailsSection? section,
  String? subTab,
}) => ProductBlockSpec(
  id: id,
  tab: tab,
  section: section,
  subTab: subTab,
  order: order,
  builder: (_, _) => const SizedBox.shrink(),
  titleKey: ErrorKeys.unknown,
  descriptionKey: ErrorKeys.unknown,
  anchorId: id,
  stage: ProductStage.identity,
  stageGroup: group,
);

void main() {
  group('identity navigation order', () {
    test('secondary navigation groups follow the new four-group order', () {
      expect(ProductStageGroup.values, [
        ProductStageGroup.identity,
        ProductStageGroup.classification,
        ProductStageGroup.description,
        ProductStageGroup.attributes,
      ]);
    });

    test('maps all unified Sales Units tabs to canonical routes', () {
      const tabs = [
        SalesUnitsTab.summary,
        SalesUnitsTab.variants,
        SalesUnitsTab.price,
        SalesUnitsTab.barcode,
        SalesUnitsTab.quantity,
      ];
      const locations = [
        ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'summary',
        ),
        ProductDetailsLocation(tab: ProductDetailsTab.variants),
        ProductDetailsLocation(tab: ProductDetailsTab.pricing),
        ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'quantity',
        ),
      ];

      for (var index = 0; index < tabs.length; index++) {
        expect(
          ProductDetailsSalesTabsMapper.locationForTab(tabs[index]),
          locations[index],
        );
        expect(
          ProductDetailsSalesTabsMapper.tabFromLocation(locations[index]),
          tabs[index],
        );
        expect(
          ProductDetailsNavigationMapper.stageFor(locations[index]),
          ProductStage.salesUnits,
        );
      }
    });

    test('tab order and sales-unit routes expose barcode navigation', () {
      expect(ProductDetailsTab.values, [
        ProductDetailsTab.basic,
        ProductDetailsTab.classification,
        ProductDetailsTab.colors,
        ProductDetailsTab.sizes,
        ProductDetailsTab.variants,
        ProductDetailsTab.details,
        ProductDetailsTab.pricing,
        ProductDetailsTab.review,
      ]);
      const barcodeLocation = ProductDetailsLocation(
        tab: ProductDetailsTab.details,
        section: ProductDetailsSection.barcodes,
      );
      expect(
        ProductDetailsNavigationMapper.stageFor(barcodeLocation),
        ProductStage.salesUnits,
      );
      expect(
        ProductDetailsNavigationMapper.locationForStage(
          ProductStage.salesUnits,
        ),
        const ProductDetailsLocation(tab: ProductDetailsTab.variants),
      );
      expect(
        ProductDetailsNavigationMapper.locationForIssue(
          ProductSectionKey.barcodes,
        ),
        barcodeLocation,
      );
    });

    test('identity anchors include type first and advanced settings last', () {
      final blocks = _blocks();
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-7'),
          blocks,
        ),
        ProductStageGroup.identity,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-1'),
          blocks,
        ),
        ProductStageGroup.identity,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(anchor: 'block-01-6'),
          blocks,
        ),
        ProductStageGroup.identity,
      );
    });

    test('description and attribute locations map to their own groups', () {
      final blocks = _blocks();
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.descriptive,
          ),
          blocks,
        ),
        ProductStageGroup.description,
      );
      expect(
        ProductDetailsNavigationMapper.groupFor(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.attributes,
          ),
          blocks,
        ),
        ProductStageGroup.attributes,
      );
    });

    test(
      'sales summary and quantity routes resolve their own stage groups',
      () {
        final blocks = [
          _block(
            'sales-summary',
            ProductStageGroup.identity,
            order: 1,
            tab: ProductDetailsTab.variants,
            subTab: 'summary',
          ),
          _block(
            'sales-quantity',
            ProductStageGroup.attributes,
            order: 2,
            tab: ProductDetailsTab.variants,
            subTab: 'quantity',
          ),
          _block(
            'sales-variants',
            ProductStageGroup.classification,
            order: 3,
            tab: ProductDetailsTab.variants,
          ),
        ];

        expect(
          ProductDetailsNavigationMapper.groupFor(
            const ProductDetailsLocation(
              tab: ProductDetailsTab.variants,
              subTab: 'summary',
            ),
            blocks,
          ),
          ProductStageGroup.identity,
        );
        expect(
          ProductDetailsNavigationMapper.groupFor(
            const ProductDetailsLocation(
              tab: ProductDetailsTab.variants,
              subTab: 'quantity',
            ),
            blocks,
          ),
          ProductStageGroup.attributes,
        );
        expect(
          ProductDetailsNavigationMapper.groupFor(
            const ProductDetailsLocation(tab: ProductDetailsTab.variants),
            blocks,
          ),
          ProductStageGroup.classification,
        );
      },
    );

    test('material validation issues navigate to the Attributes section', () {
      expect(
        ProductDetailsNavigationMapper.locationForIssue(
          ProductSectionKey.descriptive,
        ),
        const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.attributes,
        ),
      );
    });

    test('category validation issues navigate to the classification tab', () {
      final blocks = _blocks();
      final location = ProductDetailsNavigationMapper.locationForIssue(
        ProductSectionKey.categories,
      );
      expect(location.tab, ProductDetailsTab.classification);
      expect(location.anchor, isNull);
      expect(
        ProductDetailsNavigationMapper.groupFor(location, blocks),
        ProductStageGroup.classification,
      );
    });
  });
}
