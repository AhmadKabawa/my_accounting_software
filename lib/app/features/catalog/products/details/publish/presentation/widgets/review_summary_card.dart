import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/entities/product_review_snapshot.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

class ReviewSummaryCard extends StatelessWidget {
  const ReviewSummaryCard({
    super.key,
    required this.snapshot,
    required this.completed,
  });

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
                  namedArgs: {
                    'complete': completed.toString(),
                    'total': snapshot.steps.length.toString(),
                  },
                ),
                type: AppTextType.bodySmall,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
          AppText(_statusMeaning(snapshot.status)),
          context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
          Wrap(
            spacing: context.ui.spacing.xs,
            runSpacing: context.ui.spacing.xs,
            children: [
              const AppText(
                ProductPublishKeys.lastUpdated,
                type: AppTextType.bodySmall,
              ),
              AppText.raw(
                snapshot.updatedAt.toLocal().toString().split('.').first,
                type: AppTextType.bodySmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }

  ({AppKey label, AppBadgeTone tone}) _status(String status) =>
      switch (status) {
        'draft' => (
          label: ProductPublishKeys.statusDraft,
          tone: AppBadgeTone.warning,
        ),
        'published' => (
          label: ProductPublishKeys.statusPublished,
          tone: AppBadgeTone.success,
        ),
        'archived' => (
          label: ProductPublishKeys.statusArchived,
          tone: AppBadgeTone.neutral,
        ),
        _ => (
          label: ProductPublishKeys.statusUnknown,
          tone: AppBadgeTone.neutral,
        ),
      };

  AppKey _statusMeaning(String status) => switch (status) {
    'draft' => ProductPublishKeys.statusMeaningDraft,
    'published' => ProductPublishKeys.statusMeaningPublished,
    'archived' => ProductPublishKeys.statusMeaningArchived,
    _ => ProductPublishKeys.statusUnknown,
  };
}
