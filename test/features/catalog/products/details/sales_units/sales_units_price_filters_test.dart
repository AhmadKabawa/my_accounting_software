import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

void main() {
  ProductVariantPricing row({
    required int id,
    required String color,
    required String size,
    String? price = '10',
  }) => ProductVariantPricing(
    variantId: id,
    sku: 'SKU-$id',
    colorName: color,
    sizeName: size,
    isActive: true,
    quantityOnHand: '1',
    effectivePrice: price,
    priceSource: price == null ? 'NONE' : 'MANUAL',
    hasFuturePrice: false,
  );

  test('applies color and size lookup filters to pricing rows', () {
    final rows = [
      row(id: 1, color: 'Red', size: 'S'),
      row(id: 2, color: 'Blue', size: 'S'),
      row(id: 3, color: 'Red', size: 'M'),
    ];
    final result = SalesUnitsPriceFilters.applyRows(
      rows,
      query: const SalesUnitsQuery(colorKey: 'id:1', sizeId: 10),
      canViewCosts: false,
      colorNamesByKey: const {'id:1': 'Red'},
      sizeNamesById: const {10: 'S'},
    );
    expect(result.map((row) => row.variantId), [1]);
  });

  test('price-alert filter uses only IDs supplied for the selected list', () {
    final result = SalesUnitsPriceFilters.applyRows(
      [
        row(id: 1, color: 'Red', size: 'S'),
        row(id: 2, color: 'Blue', size: 'M'),
      ],
      query: const SalesUnitsQuery(
        priceIssue: SalesUnitsPriceIssueFilter.priceAlerts,
      ),
      canViewCosts: false,
      priceAlertVariantIds: const {2},
    );
    expect(result.map((row) => row.variantId), [2]);
  });

  test('an unresolved lookup key does not silently disable the filter', () {
    final result = SalesUnitsPriceFilters.applyRows(
      [row(id: 1, color: 'Red', size: 'S')],
      query: const SalesUnitsQuery(colorKey: 'id:404'),
      canViewCosts: false,
    );
    expect(result, isEmpty);
  });
}
