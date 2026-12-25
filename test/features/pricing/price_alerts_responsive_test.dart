import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/domain/product_price_alerts.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/presentation/widgets/price_alerts_list.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_ui_status.dart';

import '../../helpers/screen_matrix.dart';

void main() {
  const product = ProductPriceAlerts(
    productId: 2,
    productName: 'منتج تجريبي',
    variantCount: 2,
    alerts: [
      PriceAlertRow(
        variantId: 3,
        sku: 'SKU-3',
        alertType: 'BELOW_COST',
        status: PricingUiStatus.ok,
      ),
      PriceAlertRow(
        variantId: 4,
        sku: 'SKU-4',
        alertType: 'BELOW_COST',
        status: PricingUiStatus.ok,
      ),
    ],
  );

  test('counts affected variants once per alert type', () {
    expect(product.variantIds, {3, 4});
    expect(product.typeCounts, {'BELOW_COST': 2});
  });

  testWidgets('one card per product at supported widths', (tester) async {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      await pumpScreenMatrix(
        tester,
        width: width,
        direction: TextDirection.rtl,
        dark: false,
        home: const Scaffold(body: PriceAlertsList(products: [product])),
      );
      expect(find.text('منتج تجريبي'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
