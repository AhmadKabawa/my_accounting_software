import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_content.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets(
    'renders compact summary sections and opens selected price list alerts',
    (tester) async {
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
      final source = SalesUnitsSummaryRead(
        productName: 'Cotton shirt',
        priceLists: const [priceList],
        currenciesById: const {
          1: ProductPricingCurrency(
            id: 1,
            label: 'US Dollar',
            code: 'USD',
            isActive: true,
            decimalPlaces: 2,
            isBase: true,
          ),
        },
        pricesByPriceList: {
          1: [_row(variantId: 1, price: '5'), _row(variantId: 2, price: '5')],
        },
        activePersistedVariantIds: const {1, 2},
        activeVariants: const [
          SalesUnitsVariantRead(
            id: 1,
            sku: 'A',
            productColorId: 1,
            sizeId: 1,
            unitId: 10,
          ),
          SalesUnitsVariantRead(
            id: 2,
            sku: 'B',
            productColorId: 2,
            sizeId: 2,
            unitId: 10,
          ),
        ],
        units: const [SalesUnitsUnitRead(id: 10, name: 'Piece')],
        barcodeEntries: const [],
        selectedPriceListId: 1,
        priceAlerts: const [
          ProductPriceAlert(
            priceListId: 1,
            variantId: 1,
            alertType: 'margin',
            status: 'warning',
          ),
        ],
      );
      final report = SalesUnitsSummaryCalculator.compute(
        source: source,
        canViewCatalog: true,
        canViewCosts: true,
        canViewPricing: true,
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
                canViewCosts: true,
                pricingAvailable: true,
                onOpenPriceAlerts: (_) => openedPriceList = true,
                onOpenMissingPrice: (_) {},
                onOpenNoRate: (_) {},
                onOpenBelowCost: (_) {},
                onOpenMissingBarcode: () => openedBarcodeIssues = true,
                onOpenMissingCost: () {},
                onOpenInactive: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Cotton shirt'), findsOneWidget);
      expect(find.textContaining('5.00'), findsOneWidget);
      expect(find.text('Retail USD'), findsNWidgets(2));
      expect(
        find.text(SalesUnitsKeys.summaryCostCurrencyUnavailable.en),
        findsOneWidget,
      );
      expect(find.byType(AppCard), findsNWidgets(7));
      expect(tester.takeException(), isNull);

      final openButtons = find.text(SalesUnitsKeys.summaryOpen.en);
      await tester.tap(openButtons.first);
      expect(openedBarcodeIssues, isTrue);
      await tester.tap(openButtons.last);
      expect(openedPriceList, isTrue);
      expect(tester.takeException(), isNull);

      var loads = 0;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AppMoneyDisplayPreferences(
                preferences: (
                  branchId: 1,
                  primary: 2,
                  secondary: 1,
                  mode: AppMoneyDisplayMode.both,
                ),
                load: (amounts, targets, kind, branch) async {
                  loads++;
                  expect((kind, branch), (AppMoneyBatchKind.price, 1));
                  expect(amounts, [Money.parse('5', 1)]);
                  expect(targets, [2, 1]);
                  return {
                    Money.parse('5', 1): {
                      2: AppMoneySecondary(
                        money: Money.parse('775', 2),
                        currency: const CurrencyDisplay(
                          currencyId: 2,
                          decimalPlaces: 0,
                          label: 'SYP',
                        ),
                      ),
                    },
                  };
                },
                child: SalesUnitsSummaryContent(
                  report: report,
                  canViewPricing: true,
                  canViewCosts: true,
                  pricingAvailable: true,
                  onOpenPriceAlerts: (_) {},
                  onOpenMissingPrice: (_) {},
                  onOpenNoRate: (_) {},
                  onOpenBelowCost: (_) {},
                  onOpenMissingBarcode: () {},
                  onOpenMissingCost: () {},
                  onOpenInactive: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(loads, 1);
      expect(find.textContaining(RegExp(r'≈.*775.*SYP')), findsOneWidget);
      expect(find.textContaining(RegExp(r'5\.00.*USD')), findsOneWidget);

      final withoutCostAccess = SalesUnitsSummaryCalculator.compute(
        source: source,
        canViewCatalog: true,
        canViewCosts: false,
        canViewPricing: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SalesUnitsSummaryContent(
                report: withoutCostAccess,
                canViewPricing: true,
                canViewCosts: false,
                pricingAvailable: true,
                onOpenPriceAlerts: (_) {},
                onOpenMissingPrice: (_) {},
                onOpenNoRate: (_) {},
                onOpenBelowCost: (_) {},
                onOpenMissingBarcode: () {},
                onOpenMissingCost: () {},
                onOpenInactive: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text(SalesUnitsKeys.summaryCostTitle.en), findsNothing);
      expect(find.text(SalesUnitsKeys.summaryMissingCost.en), findsNothing);
      expect(find.text(SalesUnitsKeys.summaryBelowCost.en), findsNothing);

      for (final size in const [
        Size(360, 800),
        Size(600, 900),
        Size(900, 1000),
        Size(1200, 1000),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
          for (final theme in [AppTheme.light(), AppTheme.dark()]) {
            await tester.pumpWidget(
              buildTestApp(
                direction: direction,
                theme: theme,
                locale: const Locale('en'),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: SalesUnitsSummaryContent(
                      report: report,
                      canViewPricing: true,
                      canViewCosts: true,
                      pricingAvailable: true,
                      onOpenPriceAlerts: (_) {},
                      onOpenMissingPrice: (_) {},
                      onOpenNoRate: (_) {},
                      onOpenBelowCost: (_) {},
                      onOpenMissingBarcode: () {},
                      onOpenMissingCost: () {},
                      onOpenInactive: () {},
                    ),
                  ),
                ),
              ),
            );
            expect(
              tester.takeException(),
              isNull,
              reason: 'size=$size direction=$direction',
            );
          }
        }
      }
      tester.view.reset();
    },
  );
}

ProductVariantPricing _row({required int variantId, required String price}) =>
    ProductVariantPricing(
      variantId: variantId,
      sku: 'SKU-$variantId',
      colorName: variantId == 1 ? 'Red' : 'Blue',
      sizeName: variantId == 1 ? 'S' : 'M',
      isActive: true,
      quantityOnHand: '2',
      hasFuturePrice: false,
      effectivePrice: price,
      effectiveCurrencyId: 1,
      priceSource: 'MANUAL',
      averageCost: '3',
      lastPurchaseCost: '3.2',
    );
