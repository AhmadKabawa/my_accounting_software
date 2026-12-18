import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('unsaved product shows a read-only pricing notice', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final scope = ProductDetailsScope(
      productId: null,
      readOnly: true,
      canManage: false,
      registry: ProductDraftRegistry(),
    );
    addTearDown(scope.registry.dispose);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(body: ProductPricingBlock(scope: scope)),
      ),
    );

    expect(find.text(ProductPricingKeys.unsavedProduct.en), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
