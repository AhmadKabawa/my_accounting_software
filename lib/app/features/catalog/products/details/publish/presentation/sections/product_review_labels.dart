import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge_style.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/product_publish_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

class ProductReviewStatusPresentation {
  const ProductReviewStatusPresentation({
    required this.label,
    required this.tone,
  });
  final AppKey label;
  final AppBadgeTone tone;
}

abstract final class ProductReviewLabels {
  static ProductReviewStatusPresentation status(String value) =>
      switch (value) {
        'draft' => const ProductReviewStatusPresentation(
          label: ProductPublishKeys.statusDraft,
          tone: AppBadgeTone.warning,
        ),
        'published' => const ProductReviewStatusPresentation(
          label: ProductPublishKeys.statusPublished,
          tone: AppBadgeTone.success,
        ),
        'archived' => const ProductReviewStatusPresentation(
          label: ProductPublishKeys.statusArchived,
          tone: AppBadgeTone.neutral,
        ),
        _ => const ProductReviewStatusPresentation(
          label: ProductPublishKeys.statusOther,
          tone: AppBadgeTone.neutral,
        ),
      };

  static AppKey statusMeaning(String value) => switch (value) {
    'draft' => ProductPublishKeys.statusMeaningDraft,
    'published' => ProductPublishKeys.statusMeaningPublished,
    'archived' => ProductPublishKeys.statusMeaningArchived,
    _ => ProductPublishFailureKeys.readinessNotLoaded,
  };

  static AppKey stepTitle(String code) => switch (code) {
    'basic' => ProductPublishKeys.stepBasic,
    'classification' => ProductPublishKeys.stepClassification,
    'colors' => ProductPublishKeys.stepColors,
    'sizes' => ProductPublishKeys.stepSizes,
    'variants' => ProductPublishKeys.stepVariants,
    'barcodes' => ProductPublishKeys.stepBarcodes,
    'images_additions' => ProductPublishKeys.stepImages,
    _ => ProductPublishKeys.stepReview,
  };

  static AppKey itemTitle(String code) => switch (code) {
    'name' => ProductPublishKeys.itemName,
    'product_type' => ProductPublishKeys.itemProductType,
    'primary_category' => ProductPublishKeys.itemPrimaryCategory,
    'genders' => ProductPublishKeys.itemGenders,
    'required_attributes' => ProductPublishKeys.itemRequiredAttributes,
    'colors' => ProductPublishKeys.itemColors,
    'sizes' => ProductPublishKeys.itemSizes,
    'active_variants' => ProductPublishKeys.itemActiveVariants,
    'variants_without_barcode' => ProductPublishKeys.itemVariantsWithoutBarcode,
    'primary_image' => ProductPublishKeys.itemPrimaryImage,
    'variants_without_price' => ProductPublishKeys.itemVariantsWithoutPrice,
    _ => ProductPublishKeys.itemPublished,
  };

  static AppKey itemState(ReviewItemState state) => switch (state) {
    ReviewItemState.blocking => ProductPublishKeys.stateBlocking,
    ReviewItemState.optionalMissing => ProductPublishKeys.stateOptionalMissing,
    ReviewItemState.notApplicable => ProductPublishKeys.stateNotApplicable,
    ReviewItemState.notStarted => ProductPublishKeys.stateNotStarted,
    ReviewItemState.complete => ProductPublishKeys.stateComplete,
    ReviewItemState.unknown => ProductPublishKeys.stateUnknown,
  };

  static AppBadgeTone itemTone(ReviewItemState state) => switch (state) {
    ReviewItemState.complete => AppBadgeTone.success,
    ReviewItemState.blocking ||
    ReviewItemState.optionalMissing => AppBadgeTone.warning,
    _ => AppBadgeTone.neutral,
  };
}
