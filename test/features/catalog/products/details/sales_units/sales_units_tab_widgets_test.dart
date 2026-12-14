import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/widgets/product_barcodes_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_pricing_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/localization/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sales_units/presentation/state/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/sales_units_view_contracts.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/test_key.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('price tab receives content and renders pending variants', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductPricingSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, canManage, canViewCosts) =>
                const Text('Injected pricing content'),
            primaryAction: SalesUnitsKeys.completePricesCount,
            completeCount: 4,
            canViewPricing: true,
            canManagePricing: true,
            canViewCosts: true,
            onCompletePrices: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More price actions'),
            pendingNewVariantCount: 2,
          ),
        ),
      ),
    );

    expect(find.text('Complete prices (4)'), findsOneWidget);
    expect(find.text('2 new variants will appear after saving.'), findsOneWidget);
    expect(find.text('Injected pricing content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cost-only access keeps prices visible but hides price actions', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductPricingSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, canManage, canViewCosts) => Text(
              canManage ? 'Editable pricing content' : 'Read-only pricing content',
            ),
            primaryAction: SalesUnitsKeys.completePricesCount,
            completeCount: 4,
            canViewPricing: true,
            canManagePricing: false,
            canViewCosts: true,
            onCompletePrices: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More price actions'),
            pendingNewVariantCount: 0,
          ),
        ),
      ),
    );

    expect(find.text('Read-only pricing content'), findsOneWidget);
    expect(find.text('Complete prices (4)'), findsNothing);
    expect(tester.takeException(), isNull);
  });


  testWidgets('catalog managers can read prices without cost access', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductPricingSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, canManage, canViewCosts) => Text(
              canViewCosts
                  ? 'Pricing with costs'
                  : 'Pricing without costs',
            ),
            primaryAction: SalesUnitsKeys.completePricesCount,
            completeCount: 4,
            canViewPricing: true,
            canManagePricing: false,
            canViewCosts: false,
            onCompletePrices: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More price actions'),
            pendingNewVariantCount: 0,
          ),
        ),
      ),
    );

    expect(find.text('Pricing without costs'), findsOneWidget);
    expect(find.text('Complete prices (4)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('price tab hides its actions and content without price access', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductPricingSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, canManage, canViewCosts) =>
                const Text('Restricted pricing content'),
            primaryAction: SalesUnitsKeys.completePricesCount,
            completeCount: 4,
            canViewPricing: false,
            canManagePricing: false,
            canViewCosts: false,
            onCompletePrices: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More price actions'),
            pendingNewVariantCount: 0,
          ),
        ),
      ),
    );

    expect(find.text(ProductPricingKeys.noPermission.en), findsOneWidget);
    expect(find.text('Restricted pricing content'), findsNothing);
    expect(find.text('Complete prices (4)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('barcode tab receives content and renders pending variants', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        home: Scaffold(
          body: ProductBarcodesSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, readOnly) =>
                const Text('Injected barcode content'),
            primaryAction: SalesUnitsKeys.completeBarcodesCount,
            completeCount: 3,
            canManageBarcodes: true,
            onCompleteBarcodes: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More barcode actions'),
            pendingNewVariantCount: 3,
          ),
        ),
      ),
    );

    expect(find.text('Complete barcodes (3)'), findsOneWidget);
    expect(find.text('3 new variants will appear after saving.'), findsOneWidget);
    expect(find.text('Injected barcode content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('barcode tab hides management actions without catalog.manage', (
    tester,
  ) async {
    final controller = SalesUnitsViewController();
    addTearDown(controller.dispose);
    var contentIsReadOnly = false;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductBarcodesSalesUnitsTab(
            controller: controller,
            contentBuilder: (state, readOnly) {
              contentIsReadOnly = readOnly;
              return const Text('Read-only barcode content');
            },
            primaryAction: SalesUnitsKeys.completeBarcodesCount,
            completeCount: 3,
            canManageBarcodes: false,
            onCompleteBarcodes: () {},
            menuEntries: const [],
            menuTooltipKey: const TestKey('More barcode actions'),
            pendingNewVariantCount: 0,
          ),
        ),
      ),
    );

    expect(find.text('Read-only barcode content'), findsOneWidget);
    expect(contentIsReadOnly, isTrue);
    expect(find.text('Complete barcodes (3)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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


  testWidgets('quantity out-of-stock filter excludes unknown quantities', (
    tester,
  ) async {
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
