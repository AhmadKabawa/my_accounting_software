import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_content.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('renders price list and issue counts with positive card spacing', (
    tester,
  ) async {
    const priceList = ProductPricingPriceList(
      id: 1,
      name: 'Retail USD',
      currencyId: 1,
      currencyCode: 'USD',
      currencyName: 'US Dollar',
      priceType: 'retail',
      isDefault: true,
      isActive: true,
    );
    final report = SalesUnitsSummaryReport(
      priceListRows: const [
        PriceListSummaryRow(
          priceList: priceList,
          kind: PriceListUniformityKind.unified,
        ),
      ],
      missingBarcodeCount: 2,
      missingCostCount: 1,
      belowCostCount: 0,
      noRateCount: 0,
      inactiveVariantsCount: 1,
    );
    var openedPriceList = false;
    var openedBarcodeIssues = false;

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SalesUnitsSummaryContent(
              report: report,
              canViewPricing: true,
              pricingAvailable: true,
              hasUnavailableSources: false,
              onOpenPriceList: (_) => openedPriceList = true,
              onOpenMissingBarcode: () => openedBarcodeIssues = true,
              onOpenMissingCost: () {},
              onOpenBelowCost: () {},
              onOpenNoRate: () {},
              onOpenInactive: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Retail USD'), findsOneWidget);
    expect(find.text(SalesUnitsKeys.summaryUnified.en), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    final cards = tester.widgetList<AppCard>(find.byType(AppCard)).toList();
    expect(cards, hasLength(6));
    final first = tester.getRect(find.byType(AppCard).at(0));
    final second = tester.getRect(find.byType(AppCard).at(1));
    expect(second.top - first.bottom, greaterThan(0));

    await tester.tap(find.text(SalesUnitsKeys.summaryOpen.en).first);
    expect(openedPriceList, isTrue);
    await tester.tap(find.text(SalesUnitsKeys.summaryOpen.en).at(1));
    expect(openedBarcodeIssues, isTrue);
    expect(tester.takeException(), isNull);
  });
}
