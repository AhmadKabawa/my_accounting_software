import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';
import '../../helpers/screen_matrix.dart';

void main() {
  testWidgets(
    'pricing alerts list remains RTL-safe and responsive at supported widths',
    (tester) async {
      for (final entry in [(360.0, 1), (600.0, 1), (900.0, 2), (1200.0, 3)]) {
        final width = entry.$1;
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: TextDirection.rtl,
          dark: false,
          home: Scaffold(
            body: PriceAlertsList(
              alerts: [
                PriceAlertRow(
                  priceListId: 1,
                  productId: 2,
                  variantId: 3,
                  sku: 'SKU-3',
                  alertType: 'BELOW_COST',
                  status: PricingUiStatus.noCost,
                  effectivePrice: '12.50',
                ),
              ],
              productNames: const {2: 'منتج تجريبي'},
              visibleCount: 1,
            ),
          ),
        );
        expect(find.text('SKU-3'), findsOneWidget);
        final grid = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, entry.$2);
      }
    },
  );
}
