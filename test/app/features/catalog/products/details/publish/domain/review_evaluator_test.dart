import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/services/review_evaluator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

void main() {
  group('ProductLifecycleTransition', () {
    test('allows only the agreed lifecycle transitions', () {
      expect(
        ProductLifecycleTransition.targetStatus(
          'draft',
          ProductLifecycleAction.publish,
        ),
        'published',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'draft',
          ProductLifecycleAction.archive,
        ),
        'archived',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.archive,
        ),
        'archived',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'archived',
          ProductLifecycleAction.restore,
        ),
        'draft',
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.publish,
        ),
        isNull,
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'archived',
          ProductLifecycleAction.archive,
        ),
        isNull,
      );
      expect(
        ProductLifecycleTransition.targetStatus(
          'published',
          ProductLifecycleAction.restore,
        ),
        isNull,
      );
    });
  });

  group('ReviewEvaluator', () {
    final evaluator = ReviewEvaluator();
    final now = DateTime.utc(2026, 12, 9);
    ProductReviewFacts facts({
      int? colors = 0,
      int? sizes = 0,
      int? variants = 0,
      int? withoutBarcode = 0,
      bool? primaryImage = false,
      int? withoutPrice = 0,
      List<MissingRequiredItem>? missing = const [],
      bool? namePresent = true,
      bool? productTypePresent = true,
      bool? primaryCategoryPresent = true,
    }) => ProductReviewFacts(
      status: 'draft',
      updatedAt: now,
      namePresent: namePresent,
      productTypePresent: productTypePresent,
      primaryCategoryPresent: primaryCategoryPresent,
      genderCount: 0,
      missingRequired: missing,
      colorCount: colors,
      sizeCount: sizes,
      activeVariantCount: variants,
      activeVariantsWithoutBarcode: withoutBarcode,
      primaryImagePresent: primaryImage,
      activeVariantsWithoutPrice: withoutPrice,
    );

    test('does not require colors or sizes', () {
      final result = evaluator.evaluate(facts());
      expect(
        result.steps[2].items.single.state,
        ReviewItemState.optionalMissing,
      );
      expect(
        result.steps[3].items.single.state,
        ReviewItemState.optionalMissing,
      );
    });

    test('marks variants without barcode as advisory', () {
      final result = evaluator.evaluate(facts(variants: 3, withoutBarcode: 2));
      expect(
        result.steps[5].items.single.state,
        ReviewItemState.optionalMissing,
      );
      expect(
        result.steps[5].items.single.target,
        const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
          anchor: 'block-03-2',
        ),
      );
      expect(result.advisoryGaps, contains('variants_without_barcode'));
    });

    test('routes missing prices to the unified price tab', () {
      final result = evaluator.evaluate(facts(variants: 3, withoutPrice: 2));
      final priceItem = result.steps[6].items.last;
      expect(
        priceItem.target,
        const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
      );
      expect(result.advisoryGaps, contains('variants_without_price'));
    });

    test('keeps failed sources unknown rather than zero', () {
      final result = evaluator.evaluate(
        facts(
          colors: null,
          sizes: null,
          variants: null,
          withoutBarcode: null,
          primaryImage: null,
          withoutPrice: null,
          missing: null,
        ),
      );
      expect(result.steps[2].items.single.state, ReviewItemState.unknown);
      expect(result.steps[3].items.single.state, ReviewItemState.unknown);
      expect(result.steps[4].items.single.state, ReviewItemState.unknown);
      expect(result.steps[1].items.last.state, ReviewItemState.unknown);
      expect(result.canPublish, isFalse);
    });

    test(
      'blocks publishing when any required field is blocking or unknown',
      () {
        final missingCategory = evaluator.evaluate(
          facts(primaryCategoryPresent: false),
        );
        expect(missingCategory.canPublish, isFalse);
        expect(missingCategory.hasBlockingItems, isTrue);

        final unknownCategory = evaluator.evaluate(
          facts(primaryCategoryPresent: null),
        );
        expect(unknownCategory.canPublish, isFalse);
        expect(unknownCategory.hasUnknownBlockingItems, isTrue);

        final complete = evaluator.evaluate(facts());
        expect(complete.canPublish, isTrue);
      },
    );

    test('required attributes are a blocking gap', () {
      final result = evaluator.evaluate(
        facts(
          missing: const [
            MissingRequiredItem(
              kind: ReviewMissingKind.attribute,
              itemId: 8,
              name: 'Material',
            ),
          ],
        ),
      );
      expect(result.missingRequired, hasLength(1));
      expect(result.steps[1].items.last.state, ReviewItemState.blocking);
    });
  });
}
