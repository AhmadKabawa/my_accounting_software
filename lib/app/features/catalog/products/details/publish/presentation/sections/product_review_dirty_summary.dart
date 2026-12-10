import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/sections/product_review_dirty_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductReviewDirtySummary extends StatelessWidget {
  const ProductReviewDirtySummary({
    super.key,
    required this.scope,
    required this.sections,
  });

  final ProductDetailsScope scope;
  final List<ProductSectionKey> sections;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      context.ui.spacing.gap(AppSpacing.smMd, axis: Axis.vertical),
      const AppText(ProductPublishKeys.dirtyWarning),
      context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
      const AppText(
        ProductPublishKeys.unsavedSectionsTitle,
        type: AppTextType.titleSmall,
      ),
      context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
      for (final sectionKey in sections)
        Padding(
          padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
          child: Row(
            children: [
              Expanded(
                child: AppText(ProductReviewDirtySections.label(sectionKey)),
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
                    : () => scope.navigateTo(
                        ProductReviewDirtySections.location(sectionKey),
                      ),
              ),
            ],
          ),
        ),
    ],
  );
}
