import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_configuration_navigation.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'configuration navigation opens sizes and reflects the selected tab ($locale)',
      (tester) async {
        useTranslations(locale);
        ProductDetailsTab? selected;

        await tester.pumpWidget(
          buildTestApp(
            locale: locale,
            home: Scaffold(
              body: ProductDetailsConfigurationNavigation(
                selected: ProductDetailsTab.colors,
                onSelected: (tab) => selected = tab,
              ),
            ),
          ),
        );

        expect(find.byType(ChoiceChip), findsNWidgets(2));
        expect(
          find.text(
            locale.languageCode == 'ar'
                ? 'مجموعات ومقاسات المنتج'
                : 'Product size groups and sizes',
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.text(
            locale.languageCode == 'ar'
                ? 'مجموعات ومقاسات المنتج'
                : 'Product size groups and sizes',
          ),
        );
        await tester.pump();

        expect(selected, ProductDetailsTab.sizes);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
