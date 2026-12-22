import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/scope_lookup_field.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/scope_picker.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  final rows = [
    for (var c = 1; c <= 5; c++)
      for (var s = 1; s <= 8; s++)
        ScopedVariant(id: (c - 1) * 8 + s, colorId: c, sizeId: s),
  ];
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('8/40 black variants $width $direction dark=$dark', (
          tester,
        ) async {
          final locale = Locale(direction == TextDirection.ltr ? 'en' : 'ar');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final scope = ByColors<int>({1});
          final selected = VariantScopeResolver.resolve(scope, rows);
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: ListView(
                  children: [
                    ScopePicker<int>(
                      scope: scope,
                      colors: const [
                        ScopeOption(1, 'Black', swatchHex: '#000000'),
                      ],
                      sizes: const [],
                      variants: const [],
                      onChanged: (_) {},
                    ),
                    ScopeSummary(
                      total: rows.length,
                      selectedLabels: selected.map((id) => 'SKU $id').toList(),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              direction == TextDirection.ltr
                  ? '8 of 40 variants affected'
                  : 'سيتأثر 8 من 40 متغيراً',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
