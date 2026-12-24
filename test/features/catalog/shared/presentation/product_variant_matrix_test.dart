import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_variant_matrix.dart';
import '../../../../helpers/localized_app.dart';

void main() {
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
                quantity: Decimal.fromInt(7),
              ),
            },
            actionFor: (_, _) => null,
            colorAction: (_) => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('450'), findsOneWidget);
    expect(find.text('7'), findsNothing);

    await tester.tap(find.text('Quantity'));
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
    expect(find.text('450'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
