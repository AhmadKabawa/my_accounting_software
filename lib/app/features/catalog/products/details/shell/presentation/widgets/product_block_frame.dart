import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

class ProductBlockFrame extends StatelessWidget {
  const ProductBlockFrame({
    super.key,
    required this.spec,
    required this.readOnly,
    required this.child,
  });

  final ProductBlockSpec spec;
  final bool readOnly;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey(spec.anchorId),
    margin: context.ui.padding.only(bottom: AppSpacing.md),
    padding: context.ui.padding.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.ui.theme.colors.surface,
      borderRadius: context.ui.radius.lg,
      border: Border.all(color: context.ui.theme.colors.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppText.raw(
              spec.id,
              type: AppTextType.labelSmall,
              color: context.ui.theme.colors.onSurfaceVariant,
            ),
            SizedBox(width: context.ui.spacing.sm),
            Expanded(
              child: AppText(spec.titleKey, type: AppTextType.titleMedium),
            ),
            AppBadge(
              label:
                  spec.badgeKey ?? ProductDetailsShellKeys.saveWithDefinition,
            ),
          ],
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppText(
          spec.descriptionKey,
          type: AppTextType.bodySmall,
          color: context.ui.theme.colors.onSurfaceVariant,
        ),
        SizedBox(height: context.ui.spacing.md),
        child,
      ],
    ),
  );
}
