import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_header_summary.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_details_header_summary.dart';

class ReviewBlock extends StatelessWidget {
  const ReviewBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) {
      return const ProductDetailsPlaceholder(
        titleKey: ProductPublishKeys.reviewTitle,
        descriptionKey: ProductPublishKeys.reviewDescription,
      );
    }
    return BlocProvider(
      create: (_) => sl<ProductReviewCubit>(param1: productId)..load(),
      child: _ReviewContent(scope: scope),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent({required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => BlocBuilder<ProductReviewCubit, ProductReviewState>(
    builder: (context, state) {
      if (state is ProductReviewLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state is ProductReviewError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppText(ProductPublishKeys.reviewLoadFailed),
            const SizedBox(height: 12),
            AppButton(
              ProductPublishKeys.retry,
              onPressed: () => context.read<ProductReviewCubit>().retry(),
              variant: AppButtonVariant.secondary,
            ),
          ],
        );
      }

      final snapshot = switch (state) {
        ProductReviewLoaded(:final snapshot) => snapshot,
        ProductReviewProcessing(:final snapshot) => snapshot,
        _ => null,
      };
      if (snapshot == null) return const SizedBox.shrink();
      final processing = state is ProductReviewProcessing;
      final dirty = scope.registry.dirtyKeys.isNotEmpty;
      final statusPresentation = ProductStatusPresentation.fromStatus(snapshot.status);
      final completed = snapshot.steps.where((step) => step.isComplete).length;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                      label: statusPresentation.label,
                      tone: statusPresentation.tone,
                      icon: statusPresentation.icon,
                    ),
                    AppText.raw(
                      ProductPublishKeys.stepsComplete.tr(
                        context: context,
                        namedArgs: {'complete': '$completed', 'total': '${snapshot.steps.length}'},
                      ),
                      type: AppTextType.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppText(_statusMeaning(snapshot.status)),
                const SizedBox(height: 8),
                AppText.raw(
                  '${ProductPublishKeys.lastUpdated.tr(context: context)}: ${snapshot.updatedAt.toLocal().toString().replaceFirst('T', ' ').split('.').first}',
                  type: AppTextType.bodySmall,
                ),
                if (dirty) ...[
                  const SizedBox(height: 12),
                  const AppText(ProductPublishKeys.dirtyWarning),
                ],
                if (!scope.canManage) ...[
                  const SizedBox(height: 8),
                  const AppText(ProductPublishKeys.noPermission),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (snapshot.missingRequired.isNotEmpty) ...[
            const AppText(ProductPublishKeys.missingRequiredTitle, type: AppTextType.titleSmall),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final missing in snapshot.missingRequired)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: AppText.raw(
                        '${missing.name} · ${missing.kind == ReviewMissingKind.attribute ? ProductPublishKeys.requiredAttribute.tr(context: context) : ProductPublishKeys.requiredOptionSet.tr(context: context)}',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ] else ...[
            const AppText(ProductPublishKeys.noReviewGaps),
            const SizedBox(height: 12),
          ],
          for (final step in snapshot.steps) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(_stepTitle(step.code), type: AppTextType.titleSmall),
                  const SizedBox(height: 8),
                  for (final item in step.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: AppText(_itemTitle(item.code))),
                          if (item.count != null) ...[
                            AppText.raw('${item.count}', type: AppTextType.codeMono),
                            const SizedBox(width: 8),
                          ],
                          AppBadge(
                            label: _itemState(item.state),
                            tone: _stateTone(item.state),
                            size: AppBadgeSize.small,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (snapshot.advisoryGaps.isNotEmpty) ...[
            AppText.raw(
              '${snapshot.advisoryGaps.length} · ${ProductPublishKeys.advisoryGaps.tr(context: context)}',
              type: AppTextType.bodySmall,
            ),
            const SizedBox(height: 10),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (snapshot.status == 'draft')
                AppButton(
                  ProductPublishKeys.publish,
                  onPressed: scope.canManage && !dirty && !processing && snapshot.missingRequired.isEmpty
                      ? () => _perform(context, ProductLifecycleAction.publish, snapshot)
                      : null,
                  isLoading: processing && state is ProductReviewProcessing && state.action == ProductLifecycleAction.publish,
                ),
              if (snapshot.status == 'draft' || snapshot.status == 'published')
                AppButton(
                  ProductPublishKeys.archive,
                  variant: AppButtonVariant.secondary,
                  onPressed: scope.canManage && !dirty && !processing
                      ? () => _perform(context, ProductLifecycleAction.archive, snapshot)
                      : null,
                  isLoading: processing && state is ProductReviewProcessing && state.action == ProductLifecycleAction.archive,
                ),
              if (snapshot.status == 'archived')
                AppButton(
                  ProductPublishKeys.restore,
                  variant: AppButtonVariant.secondary,
                  onPressed: scope.canManage && !dirty && !processing
                      ? () => _perform(context, ProductLifecycleAction.restore, snapshot)
                      : null,
                  isLoading: processing && state is ProductReviewProcessing && state.action == ProductLifecycleAction.restore,
                ),
            ],
          ),
        ],
      );
    },
  );

  Future<void> _perform(
    BuildContext context,
    ProductLifecycleAction action,
    ProductReviewSnapshot snapshot,
  ) async {
    final message = switch (action) {
      ProductLifecycleAction.publish when snapshot.advisoryGaps.isNotEmpty =>
        ProductPublishKeys.confirmPublishGaps.tr(
          context: context,
          namedArgs: {'count': '${snapshot.advisoryGaps.length}'},
        ),
      ProductLifecycleAction.archive => ProductPublishKeys.confirmArchive.tr(context: context),
      ProductLifecycleAction.restore => ProductPublishKeys.confirmRestore.tr(context: context),
      _ => null,
    };
    if (message != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(MaterialLocalizations.of(dialogContext).cancelButtonLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(MaterialLocalizations.of(dialogContext).okButtonLabel),
            ),
          ],
        ),
      );
      if (!context.mounted || confirmed != true) return;
    }

    final cubit = context.read<ProductReviewCubit>();
    await cubit.change(action);
    if (!context.mounted) return;
    final next = cubit.state;
    if (next is ProductReviewLoaded && next.snapshot.status != snapshot.status) {
      scope.events?.publish(StatusChanged(next.snapshot.status));
    }
  }

  AppKey _statusMeaning(String status) => switch (status) {
    'draft' => ProductPublishKeys.statusMeaningDraft,
    'published' => ProductPublishKeys.statusMeaningPublished,
    'archived' => ProductPublishKeys.statusMeaningArchived,
    _ => ProductPublishKeys.readinessNotLoaded,
  };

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

