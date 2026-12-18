import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_sales_units_body_layout.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'variants primary action opens add mode through its dedicated entry',
    (tester) async {
      setScreenSize(tester, const Size(1366, 900));
      final controller = SalesUnitsViewController(
        initialTab: SalesUnitsTab.variants,
      );
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: registry,
        salesUnitsViewController: controller,
      );
      addTearDown(() {
        scope.dispose();
        registry.dispose();
      });

      var taskOpened = false;
      var addOpened = false;
      scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] = (action) {
        taskOpened = true;
      };

      scope.openSalesUnitsAdd = () => addOpened = true;

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: ProductSalesUnitsBodyLayout(
              tabs: const Text('variants content'),
              scope: scope,
              previewColumnBuilder: ({required isDesktop}) =>
                  const Text('preview'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(SalesUnitsShellKeys.primaryAdd.en));
      expect(addOpened, isTrue);
      expect(taskOpened, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('read-only and non-managers cannot invoke the variants panel', (
    tester,
  ) async {
    for (final config in [
      (readOnly: true, canManage: true),
      (readOnly: false, canManage: false),
    ]) {
      final controller = SalesUnitsViewController(
        initialTab: SalesUnitsTab.variants,
      );
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: config.readOnly,
        canManage: config.canManage,
        registry: registry,
        salesUnitsViewController: controller,
      );
      scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] = (_) {};
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: ProductSalesUnitsBodyLayout(
              tabs: const Text('variants content'),
              scope: scope,
              previewColumnBuilder: ({required isDesktop}) =>
                  const Text('preview'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.widget<AppSplitButton>(
        find
            .ancestor(
              of: find.text(SalesUnitsShellKeys.primaryAdd.en),
              matching: find.byType(AppSplitButton),
            )
            .first,
      );
      expect(button.onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
      registry.dispose();
    }
    expect(tester.takeException(), isNull);
  });
}
