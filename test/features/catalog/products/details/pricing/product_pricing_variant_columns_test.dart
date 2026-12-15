import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_list_price_cell.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_cells.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_columns.dart';

void main() {
  const retail = ProductPricingPriceList(
    id: 1,
    name: 'Retail EUR',
    currencyId: 10,
    currencyCode: 'EUR',
    currencyName: 'Euro',
    priceType: 'RETAIL',
    isDefault: true,
    isActive: true,
  );
  const wholesale = ProductPricingPriceList(
    id: 2,
    name: 'Wholesale USD',
    currencyId: 20,
    currencyCode: 'USD',
    currencyName: 'US Dollar',
    priceType: 'WHOLESALE',
    isDefault: false,
    isActive: true,
  );
  const retailRow = ProductVariantPricing(
    variantId: 7,
    sku: 'SKU-7',
    isActive: true,
    quantityOnHand: '0',
    hasFuturePrice: false,
    priceSource: 'MANUAL',
    effectivePrice: '12',
  );
  const wholesaleRow = ProductVariantPricing(
    variantId: 7,
    sku: 'SKU-7',
    isActive: true,
    quantityOnHand: '0',
    hasFuturePrice: false,
    priceSource: 'RULE',
    effectivePrice: '18',
  );

  testWidgets('builds a separate price column for every active price list', (tester) async {
    final state = ProductPricingState(
      priceLists: const [retail, wholesale],
      selectedPriceList: retail,
      variants: const [retailRow],
      pricesByPriceList: const {
        1: [retailRow],
        2: [wholesaleRow],
      },
      currenciesById: const {
        10: ProductPricingCurrency(
          id: 10,
          label: 'Euro',
          code: 'EUR',
          isActive: true,
          decimalPlaces: 2,
        ),
        20: ProductPricingCurrency(
          id: 20,
          label: 'US Dollar',
          code: 'USD',
          isActive: true,
          decimalPlaces: 2,
        ),
      },
    );
    late List<DataTableColumn<ProductVariantPricing>> columns;
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (value) {
            context = value;
            columns = ProductPricingVariantColumns.build(
              state,
              ProductPricingVariantCells(state),
              const {},
              retail,
              canViewCosts: false,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    final priceColumns = columns.where((column) => column.labelText != null).toList();
    expect(priceColumns.map((column) => column.labelText), [
      'Retail EUR',
      'Wholesale USD',
    ]);
    final wholesaleCell = priceColumns.last.cellBuilder(context, retailRow);
    expect(wholesaleCell, isA<ProductPricingListPriceCell>());
    final typedCell = wholesaleCell as ProductPricingListPriceCell;
    expect(typedCell.row.effectivePrice, '18');
    expect(typedCell.list.currencyCode, 'USD');
  });
}
