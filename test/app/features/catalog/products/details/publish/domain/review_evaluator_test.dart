import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/services/review_evaluator.dart';

void main() {
  group('ReviewEvaluator', () {
    const evaluator = ReviewEvaluator();
    final updatedAt = DateTime.utc(2026, 12, 10);

    ProductReviewFacts facts({
      int? colors = 0,
      int? sizes = 0,
      int? variants = 0,
      int? withoutBarcode = 0,
      bool? primaryImage = false,
      int? withoutPrice = 0,
      List<MissingRequiredItem>? missing = const [],
    }) => ProductReviewFacts(
      status: 'draft',
      updatedAt: updatedAt,
      namePresent: true,
      productTypePresent: true,
      primaryCategoryPresent: true,
      genderCount: 0,
      missingRequired: missing,
      colorCount: colors,
      sizeCount: sizes,
      activeVariantCount: variants,
      activeVariantsWithoutBarcode: withoutBarcode,
      primaryImagePresent: primaryImage,
      activeVariantsWithoutPrice: withoutPrice,
    );

    test('colors and sizes remain optional', () {
      final snapshot = evaluator.evaluate(facts());
      expect(snapshot.steps[2].items.single.state, ReviewItemState.optionalMissing);
      expect(snapshot.steps[3].items.single.state, ReviewItemState.optionalMissing);
    });

    test('barcode and price gaps are advisory and price has no target', () {
      final snapshot = evaluator.evaluate(
        facts(variants: 3, withoutBarcode: 2, withoutPrice: 1),
      );
      expect(snapshot.steps[5].items.single.state, ReviewItemState.optionalMissing);
      expect(snapshot.steps[6].items.last.state, ReviewItemState.optionalMissing);
      expect(snapshot.steps[6].items.last.target, isNull);
      expect(snapshot.advisoryGaps, contains('variants_without_barcode'));
      expect(snapshot.advisoryGaps, contains('variants_without_price'));
    });

    test('unavailable sources stay unknown instead of becoming zero', () {
      final snapshot = evaluator.evaluate(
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
      expect(snapshot.steps[2].items.single.state, ReviewItemState.unknown);
      expect(snapshot.steps[3].items.single.state, ReviewItemState.unknown);
      expect(snapshot.steps[4].items.single.state, ReviewItemState.unknown);
      expect(snapshot.steps[1].items.last.state, ReviewItemState.unknown);
    });

    test('required attribute is a blocking item', () {
      final snapshot = evaluator.evaluate(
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
      expect(snapshot.missingRequired, hasLength(1));
      expect(snapshot.steps[1].items.last.state, ReviewItemState.blocking);
    });

    test('option set remains identifiable as a separate missing kind', () {
      final snapshot = evaluator.evaluate(
        facts(
          missing: const [
            MissingRequiredItem(
              kind: ReviewMissingKind.optionSet,
              itemId: 11,
              name: 'Fit',
            ),
          ],
        ),
      );
      expect(snapshot.missingRequired.single.kind, ReviewMissingKind.optionSet);
    });
  });
}
