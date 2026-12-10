import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_lifecycle_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductReviewContent extends StatelessWidget {
  const ProductReviewContent({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) => BlocBuilder<
    ProductDraftCoordinatorCubit,
    ProductDraftCoordinatorState
  >(
    builder: (context, coordinatorState) => BlocBuilder<ProductReviewCubit, ProductReviewState>(
    builder: (context, state) {
      if (state is ProductReviewLoading) {
        return const Center(child: AppLoadingIndicator());
      }
      if (state is ProductReviewError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppText(ProductPublishKeys.reviewLoadFailed),
            context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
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
      final action = switch (state) {
        ProductReviewProcessing(:final action) => action,
        _ => null,
      };
      final processing = action != null;
      final dirty = coordinatorState.dirtyCount > 0;
      final statusPresentation = ProductReviewLabels.status(snapshot.status);
      final completed = snapshot.steps.where((step) => step.isComplete).length;
      final dirtySections = scope.registry.dirtyKeys.toList()
        ..sort((left, right) => left.index.compareTo(right.index));

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppBadge(
                      label: statusPresentation.label,
                      tone: statusPresentation.tone,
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
                context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
                AppText(ProductReviewLabels.statusMeaning(snapshot.status)),
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                AppText.raw(
                  '${ProductPublishKeys.lastUpdated.tr(context: context)}: ${AppDateFormatter.format(snapshot.updatedAt, localizations: MaterialLocalizations.of(context))}',
                  type: AppTextType.bodySmall,
                ),
                if (dirty) ...[
                  context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
                  const AppText(ProductPublishKeys.dirtyWarning),
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                  AppButton(
                    ProductPublishKeys.saveNow,
                    onPressed: scope.onSave == null || coordinatorState.status == SaveStatus.saving
                        ? null
                        : () => scope.onSave!(),
                    isLoading: coordinatorState.status == SaveStatus.saving,
                  ),
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                  const AppText(
                    ProductPublishKeys.unsavedSectionsTitle,
                    type: AppTextType.titleSmall,
                  ),
                  context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
                  for (final sectionKey in dirtySections)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppText(_dirtySectionLabel(sectionKey)),
                          ),
                          AppBadge(
                            label: ProductPublishKeys.unsavedBadge,
                            tone: AppBadgeTone.warning,
                            size: AppBadgeSize.small,
                          ),
                          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                          AppButton(
                            ProductPublishKeys.goToSection,
                            variant: AppButtonVariant.secondary,
                            onPressed: scope.onNavigate == null
                                ? null
                                : () => scope.navigateTo(_dirtySectionLocation(sectionKey)),
                          ),
                        ],
                      ),
                    ),
                ],
                if (!scope.canManage) ...[
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                  const AppText(ProductPublishKeys.noPermission),
                ],
              ],
            ),
          ),
          context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
          if (snapshot.missingRequired.isNotEmpty) ...[
            const AppText(ProductPublishKeys.missingRequiredTitle, type: AppTextType.titleSmall),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final missing in snapshot.missingRequired)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: AppText.raw(
                              '${missing.name} · ${missing.kind == ReviewMissingKind.attribute ? ProductPublishKeys.requiredAttribute.tr(context: context) : ProductPublishKeys.requiredOptionSet.tr(context: context)}',
                            ),
                          ),
                          if (missing.kind == ReviewMissingKind.attribute) ...[
                            context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                            AppButton(
                              ProductPublishKeys.goToItem,
                              variant: AppButtonVariant.secondary,
                              onPressed: scope.onNavigate == null
                                  ? null
                                  : () => scope.navigateTo(
                                      ProductDetailsLocation(
                                        tab: ProductDetailsTab.details,
                                        section: ProductDetailsSection.attributes,
                                        anchor: 'attribute:${missing.itemId}',
                                      ),
                                    ),
                            ),
                          ] else ...[
                            context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                            const AppText(
                              ProductPublishKeys.optionSetNoEditor,
                              type: AppTextType.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
          ] else ...[
            const AppText(ProductPublishKeys.noReviewGaps),
            context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
          ],
          for (final step in snapshot.steps) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(ProductReviewLabels.stepTitle(step.code), type: AppTextType.titleSmall),
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                  for (final item in step.items)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: AppText(ProductReviewLabels.itemTitle(item.code))),
                          if (item.count != null) ...[
                            AppText.raw('${item.count}', type: AppTextType.codeMono),
                            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                          ],
                          AppBadge(
                            label: ProductReviewLabels.itemState(item.state),
                            tone: ProductReviewLabels.itemTone(item.state),
                            size: AppBadgeSize.small,
                          ),
                          if (item.target != null &&
                              item.state != ReviewItemState.complete &&
                              item.state != ReviewItemState.notApplicable &&
                              item.state != ReviewItemState.notStarted) ...[
                            context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                            AppButton(
                              ProductPublishKeys.goToItem,
                              variant: AppButtonVariant.secondary,
                              onPressed: scope.onNavigate == null
                                  ? null
                                  : () => scope.navigateTo(item.target!),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
          if (snapshot.advisoryGaps.isNotEmpty) ...[
            AppText.raw(
              '${snapshot.advisoryGaps.length} · ${ProductPublishKeys.advisoryGaps.tr(context: context)}',
              type: AppTextType.bodySmall,
            ),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.sm,
            children: [
              if (snapshot.status == 'draft')
                AppButton(
                  ProductPublishKeys.publish,
                  onPressed: scope.canManage && !dirty && !processing && snapshot.missingRequired.isEmpty
                      ? () => ProductReviewLifecycleActions.perform(context, ProductLifecycleAction.publish, snapshot, scope)
                      : null,
                  isLoading: processing && action == ProductLifecycleAction.publish,
                ),
              if (snapshot.status == 'draft' || snapshot.status == 'published')
                AppButton(
                  ProductPublishKeys.archive,
                  variant: AppButtonVariant.secondary,
                  onPressed: scope.canManage && !dirty && !processing
                      ? () => ProductReviewLifecycleActions.perform(context, ProductLifecycleAction.archive, snapshot, scope)
                      : null,
                  isLoading: processing && action == ProductLifecycleAction.archive,
                ),
              if (snapshot.status == 'archived')
                AppButton(
                  ProductPublishKeys.restore,
                  variant: AppButtonVariant.secondary,
                  onPressed: scope.canManage && !dirty && !processing
                      ? () => ProductReviewLifecycleActions.perform(context, ProductLifecycleAction.restore, snapshot, scope)
                      : null,
                  isLoading: processing && action == ProductLifecycleAction.restore,
                ),
            ],
          ),
        ],
      );
    },
    ),
  );

  AppKey _dirtySectionLabel(ProductSectionKey key) => switch (key) {
    ProductSectionKey.header => ProductPublishKeys.unsavedBasic,
    ProductSectionKey.categories => ProductPublishKeys.unsavedCategories,
    ProductSectionKey.genders => ProductPublishKeys.unsavedGenders,
    ProductSectionKey.sizeGroups || ProductSectionKey.sizes =>
      ProductPublishKeys.unsavedSizes,
    ProductSectionKey.colors => ProductPublishKeys.unsavedColors,
    ProductSectionKey.descriptive => ProductPublishKeys.unsavedDescriptive,
    ProductSectionKey.attributes => ProductPublishKeys.unsavedAttributes,
    ProductSectionKey.variants => ProductPublishKeys.unsavedVariants,
    ProductSectionKey.barcodes => ProductPublishKeys.unsavedBarcodes,
    ProductSectionKey.productImages || ProductSectionKey.colorImages =>
      ProductPublishKeys.unsavedImages,
  };

  ProductDetailsLocation _dirtySectionLocation(ProductSectionKey key) =>
      switch (key) {
        ProductSectionKey.header ||
        ProductSectionKey.categories ||
        ProductSectionKey.genders => const ProductDetailsLocation(
          tab: ProductDetailsTab.basic,
        ),
        ProductSectionKey.sizeGroups ||
        ProductSectionKey.sizes => const ProductDetailsLocation(
          tab: ProductDetailsTab.sizes,
        ),
        ProductSectionKey.colors => const ProductDetailsLocation(
          tab: ProductDetailsTab.colors,
        ),
        ProductSectionKey.descriptive => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.descriptive,
        ),
        ProductSectionKey.attributes => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.attributes,
        ),
        ProductSectionKey.variants => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        ProductSectionKey.barcodes => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        ProductSectionKey.productImages ||
        ProductSectionKey.colorImages => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.images,
        ),
      };
}
