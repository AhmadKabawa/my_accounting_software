import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_lifecycle_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_lifecycle_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductReviewSnapshotSections extends StatelessWidget {
  const ProductReviewSnapshotSections({
    super.key,
    required this.snapshot,
    required this.scope,
    required this.processing,
    required this.action,
    required this.dirty,
  });

  final ProductReviewSnapshot snapshot;
  final ProductDetailsScope scope;
  final bool processing;
  final ProductLifecycleAction? action;
  final bool dirty;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
                context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
                if (!snapshot.canPublish) ...[
                  AppText(
                    snapshot.hasUnknownBlockingItems
                        ? ProductPublishKeys.readinessNotLoaded
                        : ProductPublishKeys.publishBlocked,
                    type: AppTextType.bodyMedium,
                    color: context.ui.theme.colors.error,
                  ),
                  context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
                ],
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
                                            anchor: missing.kind == ReviewMissingKind.attribute
                                                ? 'attribute:${missing.itemId}'
                                                : 'option_set:${missing.itemId}',
                                          ),
                                        ),
                                ),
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
                if (snapshot.advisoryGaps.contains('variants_without_price') ||
                    snapshot.advisoryGaps.contains('variants_without_cost')) ...[
                  const AppText(ProductPricingKeys.reviewPricingReminder),
                  context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
                  AppButton(
                    ProductPricingKeys.title,
                    variant: AppButtonVariant.secondary,
                    onPressed: scope.onNavigate == null
                        ? null
                        : () => scope.navigateTo(const ProductDetailsLocation(tab: ProductDetailsTab.pricing)),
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
                        onPressed: scope.canManage && !dirty && !processing && snapshot.canPublish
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
}
