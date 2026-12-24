import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_variant_matrix.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_matrix_selection.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  test('overlapping colour and size selections toggle actual IDs', () {
    final selection = ProductMatrixSelection();
    selection.toggle({1, 2});
    selection.toggle({2, 3});
    expect(selection.ids, {1, 2, 3});
    selection.toggle({1, 2});
    expect(selection.ids, {3});
    selection.retain([1, 2]);
    expect(selection.ids, isEmpty);
  });

  testWidgets('colour selection opens only the permitted price action', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(360, 900));
    Set<int>? opened;
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        direction: TextDirection.ltr,
        theme: AppTheme.light(),
        home: Scaffold(
          body: ProductVariantMatrix(
            product: ProductContext(
              id: 1,
              name: 'Model',
              modelCode: null,
              status: 'published',
              activeCount: 2,
              inactiveCount: 0,
              colors: const [
                ProductContextDimension(id: 2, name: 'Ink', count: 2),
              ],
              sizes: const [
                ProductContextDimension(id: 3, name: 'XL', count: 1),
                ProductContextDimension(id: 4, name: 'L', count: 1),
              ],
              variants: const [
                ProductContextVariant(
                  id: 5, sku: 'INK-XL', active: true, colorId: 2, sizeId: 3,
                ),
                ProductContextVariant(
                  id: 6, sku: 'INK-L', active: true, colorId: 2, sizeId: 4,
                ),
              ],
            ),
            facts: {
              5: ProductVariantFacts(price: Decimal.fromInt(10)),
              6: ProductVariantFacts(price: Decimal.fromInt(20)),
            },
            actionFor: (_, _) => null,
            onEditPrice: (ids) => opened = ids,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ink'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    expect(find.text('Edit cost'), findsNothing);
    await tester.tap(find.text('Edit price'));
    expect(opened, {5, 6});
    await tester.tap(find.text('\u206610\u2069'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows one measure at a time', (tester) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(900, 900));
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        direction: TextDirection.ltr,
        theme: AppTheme.light(),
        home: Scaffold(
          body: ProductVariantMatrix(
            product: ProductContext(
              id: 1,
              name: 'Model',
              modelCode: null,
              status: 'published',
              activeCount: 1,
              inactiveCount: 0,
              colors: const [
                ProductContextDimension(id: 2, name: 'Ink', count: 1),
              ],
              sizes: const [
                ProductContextDimension(id: 3, name: 'XL', count: 1),
              ],
              variants: const [
                ProductContextVariant(
                  id: 4,
                  sku: 'M-INK-XL',
                  active: true,
                  colorId: 2,
                  sizeId: 3,
                ),
              ],
            ),
            facts: {
              4: ProductVariantFacts(
                price: Decimal.fromInt(450),
                priceCurrencyId: 1,
                priceCurrencyCode: 'USD',
                quantity: Decimal.fromInt(7),
              ),
            },
            actionFor: (_, _) => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('\u2066450\u2069\u00a0USD'), findsOneWidget);
    expect(find.text('\u20667\u2069'), findsNothing);

    await tester.tap(find.text('Quantity'));
    await tester.pumpAndSettle();
    expect(find.text('\u20667\u2069'), findsOneWidget);
    expect(find.text('\u2066450\u2069\u00a0USD'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
