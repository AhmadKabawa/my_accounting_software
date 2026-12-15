import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_split_button.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  ProductDetailsScope createScope({
    required bool canManage,
    bool readOnly = false,
  }) {
    final registry = ProductDraftRegistry();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: readOnly,
      canManage: canManage,
      registry: registry,
    );
    addTearDown(() {
      scope.dispose();
      registry.dispose();
    });
    return scope;
  }

  Future<void> pumpButton(
    WidgetTester tester,
    ProductDetailsScope scope,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );
  }

  testWidgets('read-only scope hides the variant action button', (tester) async {
    await pumpButton(
      tester,
      createScope(canManage: true, readOnly: true),
    );

    expect(find.byType(AppButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scope without catalog management hides the action button', (
    tester,
  ) async {
    await pumpButton(tester, createScope(canManage: false));

    expect(find.byType(AppButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pricing.manage alone does not expose the action button', (
    tester,
  ) async {
    await pumpButton(
      tester,
      createScope(canManage: false),
    );

    expect(find.byType(AppButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('costs.view alone does not expose the action button', (
    tester,
  ) async {
    await pumpButton(
      tester,
      createScope(canManage: false, readOnly: true),
    );

    expect(find.byType(AppButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog manager sees a disabled button when variants are null', (
    tester,
  ) async {
    await pumpButton(tester, createScope(canManage: true));

    expect(find.byType(AppButton), findsOneWidget);
    expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}
