import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_activity.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_recent_activity.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'recent activity shows at most five events at every required size',
    (tester) async {
      addTearDown(tester.view.reset);
      final events = [
        for (var index = 0; index < 6; index++)
          ProductActivity(
            module: 'cost',
            eventId: '$index',
            scope: const {},
            occurredAt: DateTime.utc(2026, 12, 22),
            variantCount: 3,
            changes: const [],
            reason: 'Reason $index',
          ),
      ];
      for (final width in [360.0, 600.0, 900.0, 1200.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        for (final direction in TextDirection.values) {
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          for (final theme in [AppTheme.light(), AppTheme.dark()]) {
            await tester.pumpWidget(
              buildTestApp(
                locale: locale,
                direction: direction,
                theme: theme,
                home: Scaffold(
                  body: ProductRecentActivity(
                    result: Future.value(
                      Right<Failure, List<ProductActivity>>(events),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Reason 0'), findsOneWidget);
            expect(find.text('Reason 4'), findsOneWidget);
            expect(find.text('Reason 5'), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );
}
