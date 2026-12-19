import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_snapshot_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';

ProductDetailsScope _scope() => ProductDetailsScope(
  productId: 91,
  readOnly: false,
  canManage: true,
  registry: ProductDraftRegistry(),
);

void main() {
  testWidgets(
    'publish action is disabled when required readiness is blocking',
    (tester) async {
      useTranslations(const Locale('en'));
      final scope = _scope();
      addTearDown(scope.registry.dispose);
      final snapshot = ProductReviewSnapshot(
        status: 'draft',
        updatedAt: DateTime.utc(2026, 12, 10),
        steps: const [
          ReviewStep(
            code: 'identity',
            titleKey: 'identity',
            items: [
              ReviewItem(
                code: 'required_attributes',
                state: ReviewItemState.blocking,
              ),
            ],
          ),
        ],
        missingRequired: const [],
        advisoryGaps: const [],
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

      final publish = tester.widget<AppButton>(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppButton &&
              widget.labelKey == ProductPublishKeys.publish,
        ),
      );
      expect(snapshot.canPublish, isFalse);
      expect(publish.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing required attribute navigates to its editor anchor', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final scope = _scope();
    addTearDown(scope.registry.dispose);
    ProductDetailsLocation? destination;
    scope.onNavigate = (location) => destination = location;
    final snapshot = ProductReviewSnapshot(
      status: 'draft',
      updatedAt: DateTime.utc(2026, 12, 10),
      steps: const [],
      missingRequired: const [
        MissingRequiredItem(
          kind: ReviewMissingKind.attribute,
          itemId: 11,
          name: 'Fabric',
        ),
      ],
      advisoryGaps: const [],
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

    final goToItem = find.byWidgetPredicate(
      (widget) =>
          widget is AppButton && widget.labelKey == ProductPublishKeys.goToItem,
    );
    expect(goToItem, findsOneWidget);
    await tester.tap(goToItem);
    await tester.pump();

    expect(destination?.tab, ProductDetailsTab.details);
    expect(destination?.section, ProductDetailsSection.attributes);
    expect(destination?.anchor, 'attribute:11');
    expect(tester.takeException(), isNull);
  });
}
