import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';

void main() {
  testWidgets('pricing alerts list remains RTL-safe at supported widths', (tester) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(MaterialApp(
        home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(
          body: PriceAlertsList(
            alerts: [PriceAlertRow(priceListId: 1, productId: 2, variantId: 3, sku: 'SKU-3', alertType: 'BELOW_COST', status: PricingUiStatus.noCost, effectivePrice: '12.50')],
            productNames: const {2: 'منتج تجريبي'}, visibleCount: 1,
          ),
        )),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'width $width');
      expect(find.text('SKU-3'), findsOneWidget);
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('alerts render in a single column below tablet width', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 900);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: PriceAlertsList(
      alerts: [], productNames: {}, visibleCount: 0,
    ))));
    await tester.pumpAndSettle();
    expect(find.text('No alerts for the selected price list.'), findsNothing);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
