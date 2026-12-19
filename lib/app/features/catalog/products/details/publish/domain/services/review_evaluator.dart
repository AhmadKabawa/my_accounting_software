import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';

class ProductReviewFacts {
  const ProductReviewFacts({
    required this.status,
    required this.updatedAt,
    required this.namePresent,
    required this.productTypePresent,
    required this.primaryCategoryPresent,
    required this.genderCount,
    required this.missingRequired,
    required this.colorCount,
    required this.sizeCount,
    required this.activeVariantCount,
    required this.activeVariantsWithoutBarcode,
    required this.primaryImagePresent,
    required this.activeVariantsWithoutPrice,
  });
  final String status;
  final DateTime updatedAt;
  final bool? namePresent;
  final bool? productTypePresent;
  final bool? primaryCategoryPresent;
  final int? genderCount;
  final List<MissingRequiredItem>? missingRequired;
  final int? colorCount;
  final int? sizeCount;
  final int? activeVariantCount;
  final int? activeVariantsWithoutBarcode;
  final bool? primaryImagePresent;
  final int? activeVariantsWithoutPrice;
}

class ReviewEvaluator {
  const ReviewEvaluator();
  ProductReviewSnapshot evaluate(ProductReviewFacts facts) {
    final missing = facts.missingRequired;
    final noVariants = facts.activeVariantCount == 0;
    final steps = <ReviewStep>[
      _step('basic', [
        _bool(
          'name',
          facts.namePresent,
          true,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.basic,
            anchor: 'block-01-1',
          ),
        ),
        _bool(
          'product_type',
          facts.productTypePresent,
          true,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.basic,
            anchor: 'block-01-7',
          ),
        ),
      ]),
      _step('classification', [
        _bool(
          'primary_category',
          facts.primaryCategoryPresent,
          true,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.basic,
            anchor: 'block-01-2',
          ),
        ),
        _count(
          'genders',
          facts.genderCount,
          false,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.basic,
            anchor: 'block-01-2',
          ),
        ),
        ReviewItem(
          code: 'required_attributes',
          count: missing?.length,
          state: missing == null
              ? ReviewItemState.unknown
              : missing.isEmpty
              ? ReviewItemState.complete
              : ReviewItemState.blocking,
          target: const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.attributes,
            anchor: 'block-01-5',
          ),
        ),
      ]),
      _step('colors', [
        _count(
          'colors',
          facts.colorCount,
          false,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.colors,
            anchor: 'block-02-1',
          ),
        ),
      ]),
      _step('sizes', [
        _count(
          'sizes',
          facts.sizeCount,
          false,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.sizes,
            anchor: 'block-02-3',
          ),
        ),
      ]),
      _step('variants', [
        _count(
          'active_variants',
          facts.activeVariantCount,
          false,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.variants,
            anchor: 'block-03-1',
          ),
        ),
      ]),
      _step('barcodes', [
        ReviewItem(
          code: 'variants_without_barcode',
          count: facts.activeVariantsWithoutBarcode,
          state: noVariants
              ? ReviewItemState.notApplicable
              : facts.activeVariantsWithoutBarcode == null
              ? ReviewItemState.unknown
              : facts.activeVariantsWithoutBarcode == 0
              ? ReviewItemState.complete
              : ReviewItemState.optionalMissing,
          target: const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.barcodes,
            anchor: 'block-03-2',
          ),
        ),
      ]),
      _step('images_additions', [
        _bool(
          'primary_image',
          facts.primaryImagePresent,
          false,
          const ProductDetailsLocation(
            tab: ProductDetailsTab.details,
            section: ProductDetailsSection.images,
            anchor: 'block-04-1',
          ),
        ),
        ReviewItem(
          code: 'variants_without_price',
          count: facts.activeVariantsWithoutPrice,
          target: const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
          state: noVariants
              ? ReviewItemState.notApplicable
              : facts.activeVariantsWithoutPrice == null
              ? ReviewItemState.unknown
              : facts.activeVariantsWithoutPrice == 0
              ? ReviewItemState.complete
              : ReviewItemState.optionalMissing,
        ),
      ]),
      _step('review', [
        ReviewItem(
          code: 'published',
          state: facts.status == 'published'
              ? ReviewItemState.complete
              : ReviewItemState.notStarted,
        ),
      ]),
    ];
    final advisory = <String>[
      if (facts.activeVariantCount == 0) 'no_active_variants',
      if ((facts.activeVariantsWithoutBarcode ?? 0) > 0)
        'variants_without_barcode',
      if (facts.primaryImagePresent == false) 'missing_primary_image',
      if ((facts.activeVariantsWithoutPrice ?? 0) > 0) 'variants_without_price',
    ];
    return ProductReviewSnapshot(
      status: facts.status,
      updatedAt: facts.updatedAt,
      steps: List.unmodifiable(steps),
      missingRequired: List.unmodifiable(missing ?? const []),
      advisoryGaps: List.unmodifiable(advisory),
    );
  }

  ReviewStep _step(String code, List<ReviewItem> items) =>
      ReviewStep(code: code, titleKey: code, items: List.unmodifiable(items));
  ReviewItem _bool(
    String code,
    bool? value,
    bool blocking,
    ProductDetailsLocation? target,
  ) => ReviewItem(
    code: code,
    state: value == null
        ? ReviewItemState.unknown
        : value
        ? ReviewItemState.complete
        : blocking
        ? ReviewItemState.blocking
        : ReviewItemState.optionalMissing,
    target: target,
  );
  ReviewItem _count(
    String code,
    int? value,
    bool blocking,
    ProductDetailsLocation? target,
  ) => ReviewItem(
    code: code,
    count: value,
    state: value == null
        ? ReviewItemState.unknown
        : value > 0
        ? ReviewItemState.complete
        : blocking
        ? ReviewItemState.blocking
        : ReviewItemState.optionalMissing,
    target: target,
  );
}
