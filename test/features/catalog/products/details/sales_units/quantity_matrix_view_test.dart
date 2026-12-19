import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_matrix_view.dart';

void main() {
  testWidgets('renders available quantities in a read-only color-size matrix', (
    tester,
  ) async {
    final rows = [
      ProductVariantPricing(
        variantId: 1,
        sku: 'RED-S',
        colorName: 'Red',
        sizeName: 'S',
        isActive: true,
        quantityOnHand: '12',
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
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductQuantityMatrixView(
            rows: rows,
            unavailableLabel: 'Not available',
          ),
        ),
      ),
    );
    expect(find.text('Red'), findsOneWidget);
    expect(find.text('Blue'), findsOneWidget);
    expect(find.text('S'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(
      tester
          .widgetList<EditableText>(find.byType(EditableText))
          .every((field) => field.readOnly),
      isTrue,
    );
  });
}
