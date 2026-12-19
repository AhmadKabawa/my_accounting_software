import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/localization/publish_keys.dart';

class ReviewAdvisoryCard extends StatelessWidget {
  const ReviewAdvisoryCard({super.key, required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          ProductPublishKeys.advisoryGaps,
          type: AppTextType.titleSmall,
        ),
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
