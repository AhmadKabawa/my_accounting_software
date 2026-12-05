import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductDetailsHeaderSummary extends StatelessWidget {
  const ProductDetailsHeaderSummary({super.key, required this.summary});

  final ProductHeaderSummary summary;

  @override
  Widget build(BuildContext context) {
    final status = switch (summary.status) {
      'draft' => ProductDetailsShellKeys.statusDraft,
      'published' => ProductDetailsShellKeys.statusPublished,
      'archived' => ProductDetailsShellKeys.statusArchived,
      _ => ProductDetailsShellKeys.statusOther,
    };
    final tone = switch (summary.status) {
      'published' => AppBadgeTone.success,
      'archived' => AppBadgeTone.warning,
      _ => AppBadgeTone.neutral,
    };
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      children: [
        AppText.raw(summary.name, type: AppTextType.titleSmall),
        if (summary.modelCode != null && summary.modelCode!.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(summary.modelCode!, type: AppTextType.codeMono),
          ),
        AppBadge(label: status, tone: tone),
        AppText.raw(
          summary.brandName ??
              ProductDetailsShellKeys.noBrand.tr(context: context),
          type: AppTextType.bodySmall,
        ),
        AppText.raw(
          '${ProductDetailsShellKeys.variantsLabel.tr(context: context)}: ${summary.variantCount}',
          type: AppTextType.bodySmall,
        ),
      ],
    );
  }
}
