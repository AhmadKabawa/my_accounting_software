import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ReviewMissingItemsCard extends StatelessWidget {
  const ReviewMissingItemsCard({super.key, required this.items, this.onNavigate});

  final List<MissingRequiredItem> items;
  final ValueChanged<ProductDetailsLocation>? onNavigate;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const AppCard(child: AppText(ProductPublishKeys.noReviewGaps));
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            ProductPublishKeys.missingRequiredTitle,
            type: AppTextType.titleSmall,
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          for (final item in items) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AppText.raw(
                    item.name,
                    type: AppTextType.bodyMedium,
                  ),
                ),
                context.ui.spacing.gap(
                  AppSpacing.xs,
                  axis: Axis.horizontal,
                ),
                AppBadge(
                  label: item.kind == ReviewMissingKind.attribute
                      ? ProductPublishKeys.requiredAttribute
                      : ProductPublishKeys.requiredOptionSet,
                  tone: AppBadgeTone.warning,
                  size: AppBadgeSize.small,
                ),
              ],
            ),
            if (onNavigate != null) ...[
              context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
              AppButton(
                ProductPublishKeys.goToItem,
                variant: AppButtonVariant.secondary,
                onPressed: () => onNavigate!(
                  ProductDetailsLocation(
                    tab: ProductDetailsTab.details,
                    section: ProductDetailsSection.attributes,
                    anchor: item.kind == ReviewMissingKind.attribute
                        ? 'attribute:${item.itemId}'
                        : 'option_set:${item.itemId}',
                  ),
                ),
              ),
            ],
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
        ],
      ),
    );
  }
}
