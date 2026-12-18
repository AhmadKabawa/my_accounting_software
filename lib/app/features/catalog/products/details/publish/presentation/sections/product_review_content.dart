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
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_snapshot_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductReviewContent extends StatelessWidget {
  const ProductReviewContent({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
    builder: (context, coordinatorState) =>
        BlocBuilder<ProductReviewCubit, ProductReviewState>(
          builder: (context, state) {
            if (state is ProductReviewLoading) {
              return const Center(child: AppLoadingIndicator());
            }
            if (state is ProductReviewError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(state.failure.messageKey),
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
            final notice = state is ProductReviewLoaded ? state.notice : null;
            final dirty = coordinatorState.dirtyCount > 0;
            final statusPresentation = ProductReviewLabels.status(
              snapshot.status,
            );
            final completed = snapshot.steps
                .where((step) => step.isComplete)
                .length;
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
                              namedArgs: {
                                'complete': '$completed',
                                'total': '${snapshot.steps.length}',
                              },
                            ),
                            type: AppTextType.bodySmall,
                          ),
                        ],
                      ),
                      context.ui.spacing.gap(
                        AppSpacing.smMd,
                        axis: Axis.vertical,
                      ),
                      AppText(
                        ProductReviewLabels.statusMeaning(snapshot.status),
                      ),
                      context.ui.spacing.gap(
                        AppSpacing.sm,
                        axis: Axis.vertical,
                      ),
                      AppText.raw(
                        '${ProductPublishKeys.lastUpdated.tr(context: context)}: ${AppDateFormatter.format(snapshot.updatedAt, localizations: MaterialLocalizations.of(context))}',
                        type: AppTextType.bodySmall,
                      ),
                      if (dirty) ...[
                        context.ui.spacing.gap(
                          AppSpacing.smMd,
                          axis: Axis.vertical,
                        ),
                        const AppText(ProductPublishKeys.dirtyWarning),
                        context.ui.spacing.gap(
                          AppSpacing.sm,
                          axis: Axis.vertical,
                        ),
                        AppButton(
                          ProductPublishKeys.saveNow,
                          onPressed:
                              scope.onSave == null ||
                                  coordinatorState.status == SaveStatus.saving
                              ? null
                              : () => scope.onSave!(),
                          isLoading:
                              coordinatorState.status == SaveStatus.saving,
                        ),
                        context.ui.spacing.gap(
                          AppSpacing.sm,
                          axis: Axis.vertical,
                        ),
                        const AppText(
                          ProductPublishKeys.unsavedSectionsTitle,
                          type: AppTextType.titleSmall,
                        ),
                        context.ui.spacing.gap(
                          AppSpacing.xs,
                          axis: Axis.vertical,
                        ),
                        for (final sectionKey in dirtySections)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: context.ui.spacing.xs,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AppText(
                                    _dirtySectionLabel(sectionKey),
                                  ),
                                ),
                                AppBadge(
                                  label: ProductPublishKeys.unsavedBadge,
                                  tone: AppBadgeTone.warning,
                                  size: AppBadgeSize.small,
                                ),
                                context.ui.spacing.gap(
                                  AppSpacing.xs,
                                  axis: Axis.horizontal,
                                ),
                                AppButton(
                                  ProductPublishKeys.goToSection,
                                  variant: AppButtonVariant.secondary,
                                  onPressed: scope.onNavigate == null
                                      ? null
                                      : () => scope.navigateTo(
                                          _dirtySectionLocation(sectionKey),
                                        ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      if (!scope.canManage) ...[
                        context.ui.spacing.gap(
                          AppSpacing.sm,
                          axis: Axis.vertical,
                        ),
                        const AppText(ProductPublishKeys.noPermission),
                      ],
                    ],
                  ),
                ),
                if (notice != null) ...[
                  AppText(
                    notice.messageKey,
                    color: context.ui.theme.colors.error,
                  ),
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                ],
                ProductReviewSnapshotSections(
                  snapshot: snapshot,
                  scope: scope,
                  processing: processing,
                  action: action,
                  dirty: dirty,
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
    ProductSectionKey.sizeGroups ||
    ProductSectionKey.sizes => ProductPublishKeys.unsavedSizes,
    ProductSectionKey.colors => ProductPublishKeys.unsavedColors,
    ProductSectionKey.descriptive => ProductPublishKeys.unsavedDescriptive,
    ProductSectionKey.attributes => ProductPublishKeys.unsavedAttributes,
    ProductSectionKey.variants => ProductPublishKeys.unsavedVariants,
    ProductSectionKey.barcodes => ProductPublishKeys.unsavedBarcodes,
    ProductSectionKey.productImages ||
    ProductSectionKey.colorImages => ProductPublishKeys.unsavedImages,
  };

  ProductDetailsLocation _dirtySectionLocation(ProductSectionKey key) =>
      switch (key) {
        ProductSectionKey.header ||
        ProductSectionKey.categories ||
        ProductSectionKey.genders => const ProductDetailsLocation(
          tab: ProductDetailsTab.classification,
        ),
        ProductSectionKey.sizeGroups || ProductSectionKey.sizes =>
          const ProductDetailsLocation(tab: ProductDetailsTab.sizes),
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
