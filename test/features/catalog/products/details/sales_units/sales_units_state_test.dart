import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_filter_sort.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_barcode_quantity_filters.dart';

void main() {
  group('SalesUnitsViewController', () {
    test('preserves search, common filters, selection and drops tab-only sorts when switching tabs', () {
      final controller = SalesUnitsViewController(
        initialTab: SalesUnitsTab.variants,
      );
      controller.setSearch('red');
      controller.setColorFilter('id:1');
      controller.setSelectedRowKeys({'id:10', 'id:11'});
      controller.setSorts([
        const FilterBarSort(SalesUnitsSortKeys.draftsFirst, true),
        const FilterBarSort(SalesUnitsSortKeys.color, true),
      ]);

      controller.setTab(SalesUnitsTab.price, canViewCosts: false);
      expect(controller.state.activeTab, SalesUnitsTab.price);
      expect(controller.state.query.search, 'red');
      expect(controller.state.query.colorKey, 'id:1');
      expect(controller.state.selectedRowKeys, {'id:10', 'id:11'});
      expect(controller.state.query.sorts, [
        const FilterBarSort(SalesUnitsSortKeys.color, true),
      ]);
    });


    test('maps every unified tab to its canonical location', () {
      expect(
        SalesUnitsViewController.locationForTab(SalesUnitsTab.summary),
        const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'summary',
        ),
      );
      expect(
        SalesUnitsViewController.locationForTab(SalesUnitsTab.variants),
        const ProductDetailsLocation(tab: ProductDetailsTab.variants),
      );
      expect(
        SalesUnitsViewController.locationForTab(SalesUnitsTab.price),
        const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
      );
      expect(
        SalesUnitsViewController.locationForTab(SalesUnitsTab.barcode),
        const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
      );
      expect(
        SalesUnitsViewController.locationForTab(SalesUnitsTab.quantity),
        const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'quantity',
        ),
      );
    });

    test('maps old and new ProductDetailsLocation targets correctly', () {
      expect(
        SalesUnitsViewController.tabFromLocation(
          const ProductDetailsLocation(tab: ProductDetailsTab.variants),
        ),
        SalesUnitsTab.variants,
      );
      expect(
        SalesUnitsViewController.tabFromLocation(
          const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
        ),
        SalesUnitsTab.price,
      );
      expect(
        SalesUnitsViewController.tabFromLocation(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.barcodes,
          ),
        ),
        SalesUnitsTab.barcode,
      );
      expect(
        SalesUnitsViewController.tabFromLocation(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.variants,
            subTab: 'summary',
          ),
        ),
        SalesUnitsTab.summary,
      );
      expect(
        SalesUnitsViewController.tabFromLocation(
          const ProductDetailsLocation(
            tab: ProductDetailsTab.variants,
            subTab: 'quantity',
          ),
        ),
        SalesUnitsTab.quantity,
      );
    });
  });

  group('SalesUnitsFilterSort', () {
    final variantsState = SalesUnitsVariantsRead(
      colors: const [
        SalesUnitsColorRead(key: 'id:1', id: 1, name: 'Red'),
        SalesUnitsColorRead(key: 'id:2', id: 2, name: 'Blue'),
      ],
      sizes: const [
        SalesUnitsSizeRead(id: 20, name: 'L', sortOrder: 30),
        SalesUnitsSizeRead(id: 10, name: 'S', sortOrder: 10),
      ],
      rows: const [
        SalesUnitsVariantRead(id: 1, productColorId: 1, sizeId: 20, sku: 'SKU-L'),
        SalesUnitsVariantRead(tempId: 't1', productColorId: 2, sizeId: 10, sku: 'SKU-S'),
        SalesUnitsVariantRead(id: 2, productColorId: 999, sizeId: 10, sku: 'SKU-BROKEN'),
      ],
    );

    test('sorts sizes by sortOrder and drafts first', () {
      final bySize = SalesUnitsFilterSort.filterAndSortVariants(
        variantsState: variantsState,
        barcodeEntries: const [],
        query: const SalesUnitsQuery(
          sorts: [FilterBarSort(SalesUnitsSortKeys.size, true)],
        ),
      );
      expect(bySize.first.sizeId, 10);
      expect(bySize.last.sizeId, 20);

      final draftsFirst = SalesUnitsFilterSort.filterAndSortVariants(
        variantsState: variantsState,
        barcodeEntries: const [],
        query: const SalesUnitsQuery(
          sorts: [FilterBarSort(SalesUnitsSortKeys.draftsFirst, true)],
        ),
      );
      expect(draftsFirst.first.tempId, 't1');
    });

    test('detects broken color or size references and hidden selected count', () {
      final broken = SalesUnitsFilterSort.filterAndSortVariants(
        variantsState: variantsState,
        barcodeEntries: const [],
        query: const SalesUnitsQuery(brokenReferenceOnly: true),
      );
      expect(broken.map((e) => e.sku), ['SKU-BROKEN']);

      expect(
        SalesUnitsFilterSort.hiddenSelectedCount(
          selectedKeys: {'id:1', 'id:2', 'temp:t1'},
          visibleKeys: {'id:2'},
        ),
        2,
      );
    });

    test('matches barcode search in variants tab', () {
      final result = SalesUnitsFilterSort.filterAndSortVariants(
        variantsState: variantsState,
        barcodeEntries: const [
          SalesUnitsBarcodeRead(
            variantId: 1,
            barcode: '6291000000012',
            barcodeType: 'EAN13',
            source: 'factory',
            isPrimary: true,
            isActive: true,
          ),
        ],
        query: const SalesUnitsQuery(search: '629100'),
      );
      expect(result.map((e) => e.id), [1]);
    });
  });


  group('SalesUnitsBarcodeQuantityFilters', () {
    ProductVariantPricing row(String? quantity) => ProductVariantPricing(
      variantId: 1,
      sku: 'SKU-1',
      isActive: true,
      quantityOnHand: quantity,
      hasFuturePrice: false,
      priceSource: 'NONE',
    );

    test('does not classify unknown inventory as out of stock', () {
      const outOfStock = SalesUnitsQuery(
        quantity: SalesUnitsQuantityFilter.outOfStock,
      );
      const inStock = SalesUnitsQuery(
        quantity: SalesUnitsQuantityFilter.inStock,
      );

      expect(
        SalesUnitsBarcodeQuantityFilters.matchesQuantity(row(null), outOfStock),
        isFalse,
      );
      expect(
        SalesUnitsBarcodeQuantityFilters.matchesQuantity(row('0'), outOfStock),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeQuantityFilters.matchesQuantity(row('-1'), outOfStock),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeQuantityFilters.matchesQuantity(row('0.5'), inStock),
        isTrue,
      );
      expect(
        SalesUnitsBarcodeQuantityFilters.matchesQuantity(row(null), inStock),
        isFalse,
      );
    });
  });

  group('SalesUnitsSummaryCalculator', () {
    test('detects unified, unifiedExcept, varied, and missing price lists', () {
      const lists = [
        ProductPricingPriceList(
          id: 1,
          name: 'Retail',
          currencyId: 1,
          currencyCode: 'USD',
          currencyName: 'USD',
          priceType: 'retail',
          isDefault: true,
          isActive: true,
        ),
        ProductPricingPriceList(
          id: 2,
          name: 'Wholesale',
          currencyId: 1,
          currencyCode: 'USD',
          currencyName: 'USD',
          priceType: 'wholesale',
          isDefault: false,
          isActive: true,
        ),
      ];
      ProductVariantPricing row(
        int id,
        String color,
        String size,
        String? price, {
        String source = 'MANUAL',
        String? margin = '20',
        String? cost = '5',
      }) => ProductVariantPricing(
        variantId: id,
        sku: 'SKU-$id',
        colorName: color,
        sizeName: size,
        isActive: true,
        quantityOnHand: '4',
        effectivePrice: price,
        priceSource: source,
        hasFuturePrice: false,
        profitMargin: margin,
        averageCost: cost,
      );

      final pricingRows = [
        row(1, 'Red', 'S', '10.00', margin: '-2'),
        row(2, 'Red', 'M', '10.00'),
        row(3, 'Red', 'L', '15.00', cost: null),
      ];
      final pricesByList = {
        1: [
          row(1, 'Red', 'S', '10.00'),
          row(2, 'Red', 'M', '10.00'),
          row(3, 'Red', 'L', '15.00'),
        ],
        2: [
          row(1, 'Red', 'S', '8.00'),
          row(2, 'Red', 'M', null, source: 'NONE'),
          row(3, 'Red', 'L', '8.00'),
        ],
      };

      final report = SalesUnitsSummaryCalculator.compute(
        source: SalesUnitsSummaryRead(
          priceLists: lists,
          pricesByPriceList: pricesByList,
          activePersistedVariantIds: {1},
          inactiveVariantsCount: 1,
          barcodeEntries: const [],
          activePricingRows: pricingRows,
        ),
        canViewCosts: true,
        canViewPricing: true,
      );

      expect(report.priceListRows[0].kind, PriceListUniformityKind.unifiedExcept);
      expect(report.priceListRows[0].exceptionLabels, ['Red / L']);
      expect(report.priceListRows[1].kind, PriceListUniformityKind.missing);
      expect(report.priceListRows[1].missingCount, 1);
      expect(report.missingBarcodeCount, 1);
      expect(report.missingCostCount, 1);
      expect(report.belowCostCount, 1);
      expect(report.inactiveVariantsCount, 1);
    });
  });
}
