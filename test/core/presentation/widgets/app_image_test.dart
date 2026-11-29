import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'image error fallback uses theme colors in light and dark modes',
    (tester) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        await tester.pumpWidget(
          buildTestApp(
            theme: theme,
            home: const Scaffold(body: AppImage.asset('missing-image.png')),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.color == theme.colorScheme.surfaceContainerHighest,
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
