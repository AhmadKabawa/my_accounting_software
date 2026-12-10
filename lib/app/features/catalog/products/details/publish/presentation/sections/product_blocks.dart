import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ReviewBlock extends StatelessWidget {
  const ReviewBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) return const AppText(ProductPublishKeys.reviewLoadFailed);
    return BlocProvider(
      create: (_) => sl<ProductReviewCubit>(param1: productId)..load(),
      child: const _ReviewContent(),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent();

  @override
  Widget build(BuildContext context) => BlocBuilder<ProductReviewCubit, ProductReviewState>(
    builder: (context, state) {
      if (state is ProductReviewLoading) return const Center(child: CircularProgressIndicator());
      if (state is ProductReviewError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(state.failure.messageKey),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
            AppButton(
              ProductPublishKeys.retry,
              onPressed: () => context.read<ProductReviewCubit>().retry(),
              variant: AppButtonVariant.secondary,
            ),
          ],
        );
      }
      if (state is! ProductReviewLoaded) return const SizedBox.shrink();
      final snapshot = state.snapshot;
      final completed = snapshot.steps.where((step) => step.isComplete).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReviewSummary(snapshot: snapshot, completed: completed),
          context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
          _RequiredGaps(items: snapshot.missingRequired),
          context.ui.spacing.gap(AppSpacing.md, axis: Axis.vertical),
          for (final step in snapshot.steps) ...[
            _ReviewStepCard(step: step),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
          if (snapshot.advisoryGaps.isNotEmpty) _AdvisoryGaps(codes: snapshot.advisoryGaps),
        ],
      );
    },
  );
}

class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.snapshot, required this.completed});
  final ProductReviewSnapshot snapshot;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final status = _status(snapshot.status);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(label: status.label, tone: status.tone),
              AppText.raw(
                ProductPublishKeys.stepsComplete.tr(
                  context: context,
                  namedArgs: {'complete': completed.toString(), 'total': snapshot.steps.length.toString()},
                ),
                type: AppTextType.bodySmall,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          AppText(_statusMeaning(snapshot.status)),
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
          AppText.raw(
            ProductPublishKeys.lastUpdated.tr(context: context) + ': ' + snapshot.updatedAt.toLocal().toString().split('.').first,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  ({AppKey label, AppBadgeTone tone}) _status(String status) => switch (status) {
    'draft' => (label: ProductPublishKeys.statusDraft, tone: AppBadgeTone.warning),
    'published' => (label: ProductPublishKeys.statusPublished, tone: AppBadgeTone.success),
    'archived' => (label: ProductPublishKeys.statusArchived, tone: AppBadgeTone.neutral),
    _ => (label: ProductPublishKeys.statusUnknown, tone: AppBadgeTone.neutral),
  };

  AppKey _statusMeaning(String status) => switch (status) {
    'draft' => ProductPublishKeys.statusMeaningDraft,
    'published' => ProductPublishKeys.statusMeaningPublished,
    'archived' => ProductPublishKeys.statusMeaningArchived,
    _ => ProductPublishKeys.statusUnknown,
  };
}

class _RequiredGaps extends StatelessWidget {
  const _RequiredGaps({required this.items});
  final List<MissingRequiredItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const AppCard(child: AppText(ProductPublishKeys.noReviewGaps));
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(ProductPublishKeys.missingRequiredTitle, type: AppTextType.titleSmall),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          for (final item in items) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: AppText.raw(item.name, type: AppTextType.bodyMedium)),
                context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                AppBadge(
                  label: item.kind == ReviewMissingKind.attribute ? ProductPublishKeys.requiredAttribute : ProductPublishKeys.requiredOptionSet,
                  tone: AppBadgeTone.warning,
                  size: AppBadgeSize.small,
                ),
              ],
            ),
            if (item.kind == ReviewMissingKind.optionSet) ...[
              context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
              const AppText(ProductPublishKeys.optionSetNoEditor, type: AppTextType.bodySmall),
            ],
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
        ],
      ),
    );
  }
}

class _ReviewStepCard extends StatelessWidget {
  const _ReviewStepCard({required this.step});
  final ReviewStep step;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: AppText(_stepTitle(step.code), type: AppTextType.titleSmall)),
            AppBadge(
              label: step.isComplete ? ProductPublishKeys.stateComplete : ProductPublishKeys.stateUnknown,
              tone: step.isComplete ? AppBadgeTone.success : AppBadgeTone.neutral,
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
                AppText.raw(item.count.toString(), type: AppTextType.codeMono),
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              ],
              AppBadge(label: _itemState(item.state), tone: _stateTone(item.state), size: AppBadgeSize.small),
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
    'variants_without_barcode' => ProductPublishKeys.itemVariantsWithoutBarcode,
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
    ReviewItemState.blocking || ReviewItemState.optionalMissing => AppBadgeTone.warning,
    _ => AppBadgeTone.neutral,
  };
}

class _AdvisoryGaps extends StatelessWidget {
  const _AdvisoryGaps({required this.codes});
  final List<String> codes;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(ProductPublishKeys.advisoryGaps, type: AppTextType.titleSmall),
        context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
        for (final code in codes)
          Padding(
            padding: context.ui.padding.only(bottom: AppSpacing.xs),
            child: AppText(_label(code)),
          ),
      ],
    ),
  );

  AppKey _label(String code) => switch (code) {
    'no_active_variants' => ProductPublishKeys.advisoryNoVariants,
    'variants_without_barcode' => ProductPublishKeys.advisoryNoBarcode,
    'missing_primary_image' => ProductPublishKeys.advisoryNoPrimaryImage,
    'variants_without_price' => ProductPublishKeys.advisoryNoPrice,
    _ => ProductPublishKeys.advisoryGaps,
  };
}
