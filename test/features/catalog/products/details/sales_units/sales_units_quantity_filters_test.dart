import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_quantity_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';

void main() {
  ProductVariantPricing row({
    required int id,
    required String color,
    required String size,
    required String? quantity,
    bool active = true,
  }) => ProductVariantPricing(
    variantId: id,
    sku: 'SKU-$id',
    colorName: color,
    sizeName: size,
    isActive: active,
    quantityOnHand: quantity,
    priceSource: 'NONE',
    hasFuturePrice: false,
  );

  const rows = [
    ProductVariantPricing(
      variantId: 1,
      sku: 'RED-S',
      colorName: 'Red',
      sizeName: 'S',
      isActive: true,
      quantityOnHand: '2',
      priceSource: 'NONE',
      hasFuturePrice: false,
    ),
    ProductVariantPricing(
      variantId: 2,
      sku: 'BLUE-M',
      colorName: 'Blue',
      sizeName: 'M',
      isActive: true,
      quantityOnHand: '0',
      priceSource: 'NONE',
      hasFuturePrice: false,
    ),
    ProductVariantPricing(
      variantId: 3,
      sku: 'RED-L',
      colorName: 'Red',
      sizeName: 'L',
      isActive: false,
      quantityOnHand: '1',
      priceSource: 'NONE',
      hasFuturePrice: false,
    ),
  ];

  test('applies color, size, status, and stock filters together', () {
    final result = SalesUnitsQuantityFilters.applyRows(
      rows,
      query: const SalesUnitsQuery(
        colorKey: 'id:1',
        sizeId: 10,
        status: SalesUnitsStatusFilter.active,
        quantity: SalesUnitsQuantityFilter.inStock,
      ),
      colorNamesByKey: const {'id:1': 'Red'},
      sizeNamesById: const {10: 'S'},
    );
    expect(result.map((item) => item.variantId), [1]);
  });

  test('sorts available quantity from lowest first', () {
    final result = SalesUnitsQuantityFilters.applyRows(
      rows,
      query: const SalesUnitsQuery(
        sorts: [FilterBarSort(SalesUnitsSortKeys.lowestFirst, true)],
      ),
      colorNamesByKey: const {},
      sizeNamesById: const {},
    );
    expect(result.map((item) => item.variantId), [2, 3, 1]);
  });
}
