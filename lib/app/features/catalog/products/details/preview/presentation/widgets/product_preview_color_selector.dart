import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';

/// Selectable color chips. [selectedKey] null means "no color selected".
class ProductPreviewColorSelector extends StatelessWidget {
  const ProductPreviewColorSelector({
    super.key,
    required this.colors,
    required this.selectedKey,
    required this.onSelected,
  });

  final List<ProductPreviewColor> colors;
  final String? selectedKey;
  final ValueChanged<ProductPreviewColor> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = colors.where((color) => color.key == selectedKey);
    final summary = selected.isEmpty ? null : selected.first.partsSummary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          children: [
            for (final color in colors)
              _ColorOption(
                color: color,
                selected: color.key == selectedKey,
                onTap: () => onSelected(color),
              ),
          ],
        ),
        if (summary != null && summary.isNotEmpty) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          AppText.raw(
            summary,
            type: AppTextType.bodySmall,
            color: context.ui.theme.colors.onSurfaceVariant,
          ),
        ],
      ],
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final ProductPreviewColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = AppSurfaceShape.pill.circular(context);
    final swatch = color.isComposite
        ? AppColorSwatch.split(hexes: color.swatchHexes)
        : AppColorSwatch(
            hex: color.swatchHexes.isEmpty ? null : color.swatchHexes.first,
          );
    return Semantics(
      button: true,
      selected: selected,
      label: color.name,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: selected ? scheme.secondaryContainer : null,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: (selected ? AppBorderWidth.thick : AppBorderWidth.thin).of(
                context,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.ui.spacing.md,
              vertical: context.ui.spacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                swatch,
                context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                Flexible(
                  child: AppText.raw(
                    color.name,
                    type: AppTextType.labelMedium,
                    maxLines: 1,
                    useEllipsis: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
