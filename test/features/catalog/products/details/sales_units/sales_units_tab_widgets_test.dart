import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('quantity tab denies access without inventory.view', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(),
            canViewInventory: false,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(
      find.text(SalesUnitsKeys.quantityPermissionDenied.en),
      findsOneWidget,
    );
    expect(find.text(SalesUnitsKeys.availableQtyColumn.en), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('out-of-stock excludes unknown quantities', (tester) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    controller.setQuantityFilter(SalesUnitsQuantityFilter.outOfStock);
    const unknown = ProductVariantPricing(
      variantId: 8,
      sku: 'SKU-UNKNOWN',
      colorName: 'Unknown',
      sizeName: 'Size',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: null,
    );
    const zero = ProductVariantPricing(
      variantId: 9,
      sku: 'SKU-ZERO',
      colorName: 'Zero',
      sizeName: 'Size',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: '0',
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: [unknown, zero]),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('SKU-UNKNOWN'), findsNothing);
    expect(find.textContaining('SKU-ZERO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity grid mode uses a read-only matrix when dimensions exist', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    controller.setViewMode(AppViewMode.grid);
    const variants = [
      ProductVariantPricing(
        variantId: 21,
        sku: 'BLUE-S',
        colorName: 'Blue',
        sizeName: 'Small',
        isActive: true,
        hasFuturePrice: false,
        priceSource: 'NONE',
        quantityOnHand: '4',
      ),
      ProductVariantPricing(
        variantId: 22,
        sku: 'RED-M',
        colorName: 'Red',
        sizeName: 'Medium',
        isActive: true,
        hasFuturePrice: false,
        priceSource: 'NONE',
        quantityOnHand: '2',
      ),
    ];

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: variants),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.byType(AppMatrixEditor), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity grid falls back when color or size is missing', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    controller.setViewMode(AppViewMode.grid);
    const variant = ProductVariantPricing(
      variantId: 23,
      sku: 'NO-DIMENSIONS',
      colorName: null,
      sizeName: 'Medium',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NONE',
      quantityOnHand: '1',
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: [variant]),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.byType(AppMatrixEditor), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quantity tab is read-only and displays available stock', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    const variant = ProductVariantPricing(
      variantId: 7,
      sku: 'SKU-7',
      colorName: 'Blue',
      sizeName: 'Large',
      isActive: true,
      hasFuturePrice: false,
      priceSource: 'NO_RULE',
      quantityOnHand: '5',
    );

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductQuantitySalesUnitsTab(
            controller: controller,
            state: const ProductPricingState(variants: [variant]),
            canViewInventory: true,
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.text(SalesUnitsKeys.readOnlyTabNotice.en), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
