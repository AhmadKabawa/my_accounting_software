import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_equation.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
      for (final size in [
        const Size(360, 800),
        const Size(600, 900),
        const Size(900, 900),
        const Size(1200, 900),
      ]) {
        for (final dark in [false, true]) {
          testWidgets(
            'equation translates at $size / $direction / '
            '${locale.languageCode} / dark=$dark',
            (tester) async {
              useTranslations(locale);
              setScreenSize(tester, size);
              await tester.pumpWidget(
                buildTestApp(
                  direction: direction,
                  locale: locale,
                  theme: dark ? AppTheme.dark() : AppTheme.light(),
                  home: const Scaffold(
                    body: ExchangeRateEquation(
                      from: 'USD',
                      rate: '1.234567',
                      to: 'EUR',
                    ),
                  ),
                ),
              );
              expect(find.textContaining('USD'), findsOneWidget);
              expect(find.textContaining('1.234567'), findsOneWidget);
              expect(find.textContaining('EUR'), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}
