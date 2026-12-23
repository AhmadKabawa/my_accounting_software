import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_activity.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_recent_activity.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'recent activity shows at most five events at every required size',
    (tester) async {
      addTearDown(tester.view.reset);
      final product = ProductContext(
        id: 1,
        name: 'Model',
        modelCode: 'M',
        status: 'published',
        activeCount: 3,
        inactiveCount: 0,
        colors: const [
          ProductContextDimension(id: 1, name: 'Ink', count: 2),
          ProductContextDimension(id: 2, name: 'Sand', count: 1),
        ],
        sizes: const [],
        variants: const [
          ProductContextVariant(id: 1, sku: 'A', active: true, colorId: 1),
          ProductContextVariant(id: 2, sku: 'B', active: true, colorId: 1),
          ProductContextVariant(id: 3, sku: 'C', active: true, colorId: 2),
        ],
      );
      final events = [
        for (var index = 0; index < 6; index++)
          ProductActivity(
            module: 'cost',
            eventId: '$index',
            scope: index == 0
                ? const {
                    'variant_ids': [1, 2],
                  }
                : const {},
            occurredAt: DateTime.utc(2026, 12, 22),
            variantCount: index == 0 ? 2 : 3,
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
                    product: product,
                    result: Future.value(
                      Right<Failure, List<ProductActivity>>(events),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Reason 0'), findsOneWidget);
            expect(
              find.text(
                'Ink · ${locale.languageCode == 'ar' ? 'كل المقاسات' : 'all sizes'}',
              ),
              findsOneWidget,
            );
            expect(find.text('Reason 4'), findsOneWidget);
            expect(find.text('Reason 5'), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );
}
