import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_panel.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import '../../../../helpers/localized_app.dart';

class _Pricing extends Fake implements ProductPricingRepository {}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('price with empty allowed lists $width $direction $dark', (
          tester,
        ) async {
          final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final controller = WorkPanelController<VariantScope<int>>();
          addTearDown(controller.dispose);
          controller.open(
            'price',
            1,
            const WholeProduct<int>(),
            WorkPanelMode.action,
          );
          final product = ProductContext(
            id: 1,
            name: 'Model',
            modelCode: 'ABC',
            status: 'published',
            activeCount: 1,
            inactiveCount: 0,
            colors: const [],
            sizes: const [],
            variants: const [
              ProductContextVariant(id: 1, sku: 'ABC-1', active: true),
            ],
          );
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: ProductPricePanel(
                  request: ProductModuleRequest(
                    product: product,
                    initialScope: const WholeProduct<int>(),
                    readOnly: false,
                    controller: controller,
                    invalidate: () {},
                    onClose: () {},
                  ),
                  pricing: _Pricing(),
                  lists: const [],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              direction == TextDirection.rtl
                  ? 'لا توجد قوائم أسعار مسموحة'
                  : 'No permitted price lists',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
