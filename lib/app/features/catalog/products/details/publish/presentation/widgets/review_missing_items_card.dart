import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

class ReviewMissingItemsCard extends StatelessWidget {
  const ReviewMissingItemsCard({super.key, required this.items});

  final List<MissingRequiredItem> items;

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
            if (item.kind == ReviewMissingKind.optionSet) ...[
              context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
              const AppText(
                ProductPublishKeys.optionSetNoEditor,
                type: AppTextType.bodySmall,
              ),
            ],
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          ],
        ],
      ),
    );
  }
}
