import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

class ReviewStepCard extends StatelessWidget {
  const ReviewStepCard({super.key, required this.step});

  final ReviewStep step;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: AppText(
                _stepTitle(step.code),
                type: AppTextType.titleSmall,
              ),
            ),
            AppBadge(
              label: _stepState(step),
              tone: _stepTone(step),
              size: AppBadgeSize.small,
            ),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
        for (final item in step.items) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: AppText(_itemTitle(item.code))),
              if (item.count != null) ...[
                AppText.raw(
                  item.count.toString(),
                  type: AppTextType.codeMono,
                ),
                context.ui.spacing.gap(
                  AppSpacing.sm,
                  axis: Axis.horizontal,
                ),
              ],
              AppBadge(
                label: _itemState(item.state),
                tone: _stateTone(item.state),
                size: AppBadgeSize.small,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
        ],
      ],
    ),
  );

  AppKey _stepTitle(String code) => switch (code) {
    'basic' => ProductPublishKeys.stepBasic,
    'classification' => ProductPublishKeys.stepClassification,
    'colors' => ProductPublishKeys.stepColors,
    'sizes' => ProductPublishKeys.stepSizes,
    'variants' => ProductPublishKeys.stepVariants,
    'barcodes' => ProductPublishKeys.stepBarcodes,
    'images_additions' => ProductPublishKeys.stepImages,
    _ => ProductPublishKeys.stepReview,
  };

  AppKey _itemTitle(String code) => switch (code) {
    'name' => ProductPublishKeys.itemName,
    'product_type' => ProductPublishKeys.itemProductType,
    'primary_category' => ProductPublishKeys.itemPrimaryCategory,
    'genders' => ProductPublishKeys.itemGenders,
    'required_attributes' => ProductPublishKeys.itemRequiredAttributes,
    'colors' => ProductPublishKeys.itemColors,
    'sizes' => ProductPublishKeys.itemSizes,
    'active_variants' => ProductPublishKeys.itemActiveVariants,
    'variants_without_barcode' =>
      ProductPublishKeys.itemVariantsWithoutBarcode,
    'primary_image' => ProductPublishKeys.itemPrimaryImage,
    'variants_without_price' => ProductPublishKeys.itemVariantsWithoutPrice,
    _ => ProductPublishKeys.itemPublished,
  };

  AppKey _itemState(ReviewItemState state) => switch (state) {
    ReviewItemState.blocking => ProductPublishKeys.stateBlocking,
    ReviewItemState.optionalMissing => ProductPublishKeys.stateOptionalMissing,
    ReviewItemState.notApplicable => ProductPublishKeys.stateNotApplicable,
    ReviewItemState.notStarted => ProductPublishKeys.stateNotStarted,
    ReviewItemState.complete => ProductPublishKeys.stateComplete,
    ReviewItemState.unknown => ProductPublishKeys.stateUnknown,
  };

  AppBadgeTone _stateTone(ReviewItemState state) => switch (state) {
    ReviewItemState.complete => AppBadgeTone.success,
    ReviewItemState.blocking || ReviewItemState.optionalMissing =>
      AppBadgeTone.warning,
    _ => AppBadgeTone.neutral,
  };

  AppKey _stepState(ReviewStep step) {
    if (step.isComplete) return ProductPublishKeys.stateComplete;
    if (step.items.any((item) => item.state == ReviewItemState.blocking)) {
      return ProductPublishKeys.stateBlocking;
    }
    if (step.items.any((item) => item.state == ReviewItemState.unknown)) {
      return ProductPublishKeys.stateUnknown;
    }
    if (step.items.any((item) => item.state == ReviewItemState.optionalMissing)) {
      return ProductPublishKeys.stateOptionalMissing;
    }
    if (step.items.every((item) => item.state == ReviewItemState.notApplicable)) {
      return ProductPublishKeys.stateNotApplicable;
    }
    return ProductPublishKeys.stateNotStarted;
  }

  AppBadgeTone _stepTone(ReviewStep step) {
    final state = _stepState(step);
    if (state == ProductPublishKeys.stateComplete) return AppBadgeTone.success;
    if (state == ProductPublishKeys.stateBlocking ||
        state == ProductPublishKeys.stateOptionalMissing) {
      return AppBadgeTone.warning;
    }
    return AppBadgeTone.neutral;
  }
}
