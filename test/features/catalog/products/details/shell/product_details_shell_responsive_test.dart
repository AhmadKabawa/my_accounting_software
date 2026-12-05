import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_navigation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_page_states.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          testWidgets(
            'details stage navigation renders at $width, $locale, $direction, dark=$dark',
            (tester) async {
              useTranslations(locale);
              ProductStage? selected;
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                textScale: locale.languageCode == 'ar' && width <= 600
                    ? 1.5
                    : 1,
                home: Scaffold(
                  body: ProductDetailsStageNavigation(
                    selected: ProductStage.configuration,
                    dirtyStages: const {
                      ProductStage.identity,
                      ProductStage.salesUnits,
                    },
                    onSelected: (stage) => selected = stage,
                  ),
                ),
              );

              expect(
                find.byType(ProductDetailsStageNavigation),
                findsOneWidget,
              );
              expect(find.byType(FilledButton), findsOneWidget);
              final selectedButton = find.byType(FilledButton);
              final selectedLabel = tester.widget<Text>(
                find.descendant(
                  of: selectedButton,
                  matching: find.byType(Text),
                ).first,
              );
              expect(
                selectedLabel.style?.color,
                Theme.of(tester.element(selectedButton)).colorScheme.onPrimary,
              );
              expect(find.byType(OutlinedButton), findsNWidgets(4));
              if (width < 1200) {
                expect(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is SingleChildScrollView &&
                        widget.scrollDirection == Axis.horizontal,
                  ),
                  findsOneWidget,
                );
                expect(find.byType(GridView), findsNothing);
              } else {
                expect(find.byType(SingleChildScrollView), findsNothing);
              }
              expect(tester.takeException(), isNull);
              await tester.tap(find.byType(OutlinedButton).first);
              expect(selected, isNotNull);
            },
          );
        }
      }
    }
  }

  testWidgets('loading state is safe across light and dark themes', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: const ProductDetailsLoadingView(),
        ),
      );
      await tester.pump();
      expect(find.byType(ProductDetailsLoadingView), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('load error retries while permission and not-found go back', (
    tester,
  ) async {
    var retries = 0;
    var backs = 0;

    useTranslations(const Locale('en'));
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        home: ProductDetailsFailureView(
          onRetry: () => retries++,
          onBack: () => backs++,
        ),
      ),
    );
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
    expect(backs, 0);

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        home: ProductDetailsFailureView(
          failure: const PermissionFailure(),
          onRetry: () => retries++,
          onBack: () => backs++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);
    await tester.tap(find.text('Back to products'));
    expect(backs, 1);

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        home: ProductDetailsFailureView(
          failure: const NotFoundFailure(),
          onRetry: () => retries++,
          onBack: () => backs++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to products'));
    expect(backs, 2);
    expect(tester.takeException(), isNull);
  });
}
