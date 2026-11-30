import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_sidebar_style.dart';

import '../../../../helpers/localized_app.dart';

double _contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  testWidgets('sidebar colors meet contrast targets in light and dark themes', (
    tester,
  ) async {
    for (final isDark in [false, true]) {
      late AppSidebarStyle style;
      await tester.pumpWidget(
        buildTestApp(
          theme: isDark ? AppTheme.dark() : AppTheme.light(),
          home: Builder(
            builder: (context) {
              style = AppSidebarStyle(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(
        _contrast(style.selectedForeground, style.selectedBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(style.foreground, style.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(style.groupHeadingForeground, style.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(style.selectedIndicator, style.selectedBackground),
        greaterThanOrEqualTo(3),
      );
      expect(_contrast(style.line, style.background), greaterThanOrEqualTo(3));
      expect(
        _contrast(style.border.end.color, style.background),
        greaterThanOrEqualTo(3),
      );
    }
  });
}
