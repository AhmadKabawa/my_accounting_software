import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';

Color? _colorOf(String? hex) {
  if (hex == null) return null;
  final clean = hex.startsWith('#') ? hex.substring(1) : hex;
  final value = clean.length == 6 ? int.tryParse(clean, radix: 16) : null;
  return value == null ? null : Color(0xFF000000 | value);
}

/// Read-only summary of a color: header with its swatches, one line per part
/// (part name followed by its color chips), and the actions at the bottom.
class ProductColorCard extends StatelessWidget {
  const ProductColorCard({
    super.key,
    required this.color,
    required this.used,
    required this.readOnly,
    required this.onEdit,
    required this.onDuplicate,
    required this.onRemove,
  });

  final ProductColor color;
  final bool used;
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final components = [for (final part in color.parts) ...part.components];
    final hasAnyHex = components.any((component) => component.hex != null);
    final hasInactive = components.any((component) => !component.isActive);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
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
                  SizedBox(width: ui.spacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.raw(color.name, type: AppTextType.titleSmall),
                      SizedBox(height: ui.spacing.xs),
                      AppText(
                        color.isComposite
                            ? ProductColorsKeys.composite
                            : ProductColorsKeys.simple,
                        type: AppTextType.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: ui.spacing.sm),
            for (final part in color.parts) _PartLine(part: part),
            if (used) ...[
              SizedBox(height: ui.spacing.xs),
              AppText(
                ProductColorsKeys.usedByVariant,
                type: AppTextType.labelSmall,
              ),
            ],
            if (hasInactive) ...[
              SizedBox(height: ui.spacing.xs),
              AppText(ProductColorsKeys.inactive, type: AppTextType.labelSmall),
            ],
            if (!readOnly) ...[
              SizedBox(height: ui.spacing.sm),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: ui.spacing.sm,
                runSpacing: ui.spacing.xs,
                children: [
                  AppButton(
                    ProductColorsKeys.edit,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: onEdit,
                  ),
                  AppButton(
                    ProductColorsKeys.duplicateColor,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: onDuplicate,
                  ),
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
            ],
          ],
        ),
      ),
    );
  }
}

class _PartLine extends StatelessWidget {
  const _PartLine({required this.part});

  final ProductColorPart part;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Padding(
      padding: EdgeInsets.only(bottom: ui.spacing.xs),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: ui.spacing.xs,
        runSpacing: ui.spacing.xs,
        children: [
          if (part.partName != null)
            AppText.raw(part.partName!, type: AppTextType.bodySmall),
          for (final component in part.components)
            _ColorChip(
              label: '${component.colorName} ${component.percentage}%',
              color: _colorOf(component.hex),
              primary: component.isPrimary,
            ),
        ],
      ),
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.label,
    required this.color,
    required this.primary,
  });

  final String label;
  final Color? color;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final border = Theme.of(context).dividerColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: ui.radius.full,
        border: Border.all(
          color: primary ? Theme.of(context).colorScheme.primary : border,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ui.spacing.sm,
          vertical: ui.spacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: ui.spacing.sm,
              height: ui.spacing.sm,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color ?? border,
              ),
            ),
            SizedBox(width: ui.spacing.xs),
            AppText.raw(label, type: AppTextType.bodySmall),
          ],
        ),
      ),
    );
  }
}
