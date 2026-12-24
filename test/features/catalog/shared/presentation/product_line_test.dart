import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_activity.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_recent_activity.dart';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_alert.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_profile.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  test('closed line alert prioritizes stock over missing price', () {
    const missingPrice = ProductRollup(
      productId: 1,
      measure: ProductRollupMeasure.price,
      distinctCount: 0,
      missingCount: 2,
      variantCount: 2,
      outOfStockCount: 0,
    );
    const outOfStock = ProductRollup(
      productId: 1,
      measure: ProductRollupMeasure.quantity,
      distinctCount: 1,
      missingCount: 0,
      variantCount: 2,
      outOfStockCount: 1,
    );
    expect(ProductLineAlert.labelFor([]), isNull);
    expect(ProductLineAlert.labelFor([missingPrice]), ProductTaskKeys.priceAlert);
    expect(
      ProductLineAlert.labelFor([missingPrice, outOfStock]),
      ProductTaskKeys.stockAlert,
    );
  });

  testWidgets('a missing activity RPC is unavailable within the panel', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    final activity = Completer<Either<Failure, List<ProductActivity>>>();
    await tester.pumpWidget(
      buildTestApp(
        locale: locale,
        home: Scaffold(body: ProductRecentActivity(result: activity.future)),
      ),
    );
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('Activity unavailable'), findsNothing);

    activity.complete(const Left(NotFoundFailure()));
    await tester.pump();

    expect(find.text('Activity unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missing rollup RPC leaves the product identity visible', (
    tester,
  ) async {
    const locale = Locale('en');
    useTranslations(locale);
    await tester.pumpWidget(
      buildTestApp(
        locale: locale,
        home: const Scaffold(
          body: ProductLine(
            profile: ProductLineProfile.catalog,
            identity: Text('Model'),
            rollups: [],
            unavailable: true,
          ),
        ),
      ),
    );
    expect(find.text('Model'), findsOneWidget);
    expect(find.text('Summary unavailable'), findsOneWidget);
  });

  testWidgets('purchase adapter never exposes denied costs', (tester) async {
    addTearDown(tester.view.reset);
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      for (final direction in TextDirection.values) {
        final locale = direction == TextDirection.rtl
            ? const Locale('ar')
            : const Locale('en');
        useTranslations(locale);
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          for (final showCosts in [false, true]) {
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: theme,
                home: Scaffold(
                  body: const ProductLineDocumentAdapterImpl().purchaseLine(
                    productId: 1,
                    identity: const Text('Model'),
                    lines: [
                      (
                        quantity: Decimal.parse('2'),
                        unitCost: Money.parse('987', 1),
                      ),
                      (
                        quantity: Decimal.parse('3'),
                        unitCost: Money.parse('987', 1),
                      ),
                    ],
                    showCosts: showCosts,
                    expanded: false,
                    onToggle: () {},
                  ),
                ),
              ),
            );
            expect(
              find.textContaining('987'),
              showCosts ? findsOneWidget : findsNothing,
            );
            expect(tester.takeException(), isNull);
          }
        }
      }
    }
  });

  testWidgets('catalog line omits cost and supports narrow disclosure', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      for (final direction in TextDirection.values) {
        final locale = direction == TextDirection.rtl
            ? const Locale('ar')
            : const Locale('en');
        useTranslations(locale);
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          var tapped = false;
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: theme,
              home: Scaffold(
                body: ProductLine(
                  profile: ProductLineProfile.catalog,
                  identity: const Text('Model'),
                  rollups: [
                    ProductRollup(
                      productId: 1,
                      measure: ProductRollupMeasure.price,
                      distinctCount: 1,
                      missingCount: 0,
                      variantCount: 3,
                      outOfStockCount: 0,
                      minimum: Decimal.parse('450'),
                      currencyId: 1,
                    ),
                    ProductRollup(
                      productId: 1,
                      measure: ProductRollupMeasure.price,
                      distinctCount: 1,
                      missingCount: 0,
                      variantCount: 3,
                      outOfStockCount: 0,
                      minimum: Decimal.parse('700'),
                      currencyId: 2,
                    ),
                    ProductRollup(
                      productId: 1,
                      measure: ProductRollupMeasure.quantity,
                      distinctCount: 2,
                      missingCount: 1,
                      variantCount: 3,
                      outOfStockCount: 1,
                      total: Decimal.parse('120'),
                    ),
                    ProductRollup(
                      productId: 1,
                      measure: ProductRollupMeasure.averageCost,
                      distinctCount: 1,
                      missingCount: 0,
                      variantCount: 3,
                      outOfStockCount: 0,
                      minimum: Decimal.parse('987'),
                      currencyId: 1,
                    ),
                  ],
                  onToggle: () => tapped = true,
                ),
              ),
            ),
          );
          expect(find.textContaining('450'), findsOneWidget);
          expect(find.textContaining('120'), findsOneWidget);
          expect(find.textContaining('+1'), findsOneWidget);
          expect(find.textContaining('700'), findsNothing);
          expect(find.textContaining('987'), findsNothing);
          expect(find.text('Model'), findsOneWidget);
          await tester.tap(
            find.byTooltip(
              direction == TextDirection.rtl
                  ? 'عرض المتغيرات'
                  : 'Show variants',
            ),
          );
          expect(tapped, isTrue);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
