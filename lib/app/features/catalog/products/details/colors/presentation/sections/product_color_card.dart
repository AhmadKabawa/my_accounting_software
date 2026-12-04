import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';

class ProductColorCard extends StatelessWidget {
  const ProductColorCard({
    super.key,
    required this.color,
    required this.used,
    required this.readOnly,
    required this.onEdit,
    required this.onRemove,
  });

  final ProductColor color;
  final bool used;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final components = [for (final part in color.parts) ...part.components];
    final hasAnyHex = components.any((component) => component.hex != null);
    final details = color.parts
        .map((part) {
          final summary = part.components
              .map(
                (component) =>
                    '${component.colorName} ${component.percentage}%',
              )
              .join(' + ');
          return part.partName == null ? summary : '${part.partName}: $summary';
        })
        .join(' • ');
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasAnyHex) ...[
                  if (components.length == 1)
                    AppColorSwatch(hex: components.single.hex)
                  else
                    AppColorSwatch.split(
                      hexes: [
                        for (final component in components) component.hex,
                      ],
                    ),
                  SizedBox(width: context.ui.spacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(color.name, type: AppTextType.titleSmall),
                      AppText(
                        color.isComposite
                            ? ProductColorsKeys.composite
                            : ProductColorsKeys.simple,
                        type: AppTextType.labelSmall,
                      ),
                    ],
                  ),
                ),
                if (!readOnly)
                  AppButton(
                    ProductColorsKeys.edit,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: onEdit,
                  ),
                if (!readOnly)
                  AppButton(
                    ProductColorsKeys.remove,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.danger,
                    onPressed: used
                        ? null
                        : () async {
                            final confirmed = await showConfirmDialog(
                              context,
                              titleKey: ProductColorsKeys.removeConfirmTitle,
                              messageKey:
                                  ProductColorsKeys.removeConfirmMessage,
                              severity: ConfirmDialogSeverity.warning,
                              confirmLabelKey: ProductColorsKeys.remove,
                            );
                            if (confirmed) onRemove();
                          },
                  ),
              ],
            ),
            SizedBox(height: context.ui.spacing.sm),
            AppText.raw(details, type: AppTextType.bodySmall),
            if (used) ...[
              SizedBox(height: context.ui.spacing.xs),
              AppText(
                ProductColorsKeys.usedByVariant,
                type: AppTextType.labelSmall,
              ),
            ],
            for (final component in components)
              if (!component.isActive)
                AppText(
                  ProductColorsKeys.inactive,
                  type: AppTextType.labelSmall,
                ),
          ],
        ),
      ),
    );
  }
}
