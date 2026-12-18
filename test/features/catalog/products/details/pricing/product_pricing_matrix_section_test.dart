import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_matrix_section.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets('D1 keeps price matrix actions visible but disabled', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: const Scaffold(
          body: ProductPricingMatrixSection(
            state: ProductPricingState(),
            canManage: true,
          ),
        ),
      ),
    );

    final buttons = tester.widgetList<AppButton>(find.byType(AppButton));
    expect(buttons, hasLength(2));
    expect(buttons.every((button) => button.onPressed == null), isTrue);
    expect(
      find.byTooltip(ProductPricingKeys.matrixDisabled.en),
      findsNWidgets(2),
    );
    expect(find.byType(AppMatrixEditor), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
