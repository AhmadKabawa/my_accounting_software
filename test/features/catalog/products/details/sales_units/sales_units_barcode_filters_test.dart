import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/filters/sales_units_barcode_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

void main() {
  const variants = [
    ProductBarcodeVariant(
      id: 1,
      sku: 'A-RED',
      productColorId: 1,
      colorName: 'Red',
      sizeName: 'S',
    ),
    ProductBarcodeVariant(
      id: 2,
      sku: 'B-BLUE',
      productColorId: 2,
      colorName: 'Blue',
      sizeName: 'M',
    ),
  ];
  const entries = [
    ProductBarcodeEntry(
      id: 10,
      variantId: 1,
      barcode: '111',
      barcodeType: 'EAN13',
      source: 'factory',
      isPrimary: true,
      isActive: true,
    ),
  ];

  test('applies common and missing-first sorts in priority order', () {
    final result = SalesUnitsBarcodeFilters.applyRows(
      variants: variants,
      entries: entries,
      localSearch: '',
      query: const SalesUnitsQuery(
        sorts: [
          FilterBarSort(SalesUnitsSortKeys.missingFirst, true),
          FilterBarSort(SalesUnitsSortKeys.sku, true),
        ],
      ),
    );
    expect(result.map((variant) => variant.id), [2, 1]);
  });

  test('retains shared color and status filtering', () {
    final result = SalesUnitsBarcodeFilters.applyRows(
      variants: variants,
      entries: entries,
      localSearch: '',
      query: const SalesUnitsQuery(
        colorKey: 'id:2',
        status: SalesUnitsStatusFilter.active,
      ),
    );
    expect(result.map((variant) => variant.id), [2]);
  });
}
