import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_snapshot_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  testWidgets(
    'pricing advisory in review navigates to the pricing tab without blocking',
    (tester) async {
      useTranslations(const Locale('en'));
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: registry,
      );
      ProductDetailsLocation? destination;
      scope.onNavigate = (value) => destination = value;
      addTearDown(registry.dispose);
      final snapshot = ProductReviewSnapshot(
        status: 'draft',
        updatedAt: DateTime.utc(2026, 12, 11),
        steps: const [],
        missingRequired: const [],
        advisoryGaps: const ['variants_without_price', 'variants_without_cost'],
      );

      await tester.pumpWidget(
        buildTestApp(
          direction: TextDirection.ltr,
          home: Scaffold(
            body: ProductReviewSnapshotSections(
              snapshot: snapshot,
              scope: scope,
              processing: false,
              action: null,
              dirty: false,
            ),
          ),
        ),
      );

      expect(find.text(ProductPublishKeys.pricingReminder.en), findsOneWidget);
      final action = find.byWidgetPredicate(
        (widget) =>
            widget is AppButton &&
            widget.labelKey == ProductPublishKeys.goPricing,
      );
      expect(action, findsOneWidget);
      await tester.tap(action);
      await tester.pump();
      expect(destination?.tab, ProductDetailsTab.pricing);
      expect(snapshot.canPublish, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
