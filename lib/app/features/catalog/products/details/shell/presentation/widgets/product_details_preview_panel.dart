import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

/// Preview slot of the page. It keeps its own card, title and message until
/// the preview stage replaces the body.
class ProductDetailsPreviewPlaceholder extends StatelessWidget {
  const ProductDetailsPreviewPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: AppSpacing.lg,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(
          AppIcons.info,
          size: AppIconSize.lg,
          tone: AppIconTone.neutral,
        ),
        context.ui.spacing.gap(AppSpacing.sm, axis: Axis.vertical),
        AppText(
          ProductDetailsShellKeys.previewTitle,
          type: AppTextType.titleSmall,
        ),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
        AppText(
          ProductDetailsShellKeys.previewPending,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
