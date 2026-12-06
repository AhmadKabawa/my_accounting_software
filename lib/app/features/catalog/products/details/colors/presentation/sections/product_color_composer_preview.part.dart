part of 'product_color_composer_parts.dart';

/// Stacked preview of every part. Each part is one full-width strip, and the
/// width of each color inside it follows its percentage.
class ProductColorPreviewBar extends StatelessWidget {
  const ProductColorPreviewBar({super.key, required this.parts});

  final List<ProductColorPartDraft> parts;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final multi = parts.length > 1;
    final partWord = ProductColorsKeys.partNumber.tr(context: context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (multi)
            Padding(
              padding: EdgeInsets.only(bottom: ui.spacing.xs),
              child: AppText.raw(
                parts[i].nameController.text.trim().isEmpty
                    ? '$partWord ${i + 1}'
                    : parts[i].nameController.text.trim(),
                type: AppTextType.labelSmall,
              ),
            ),
          _PreviewStrip(part: parts[i]),
          SizedBox(height: ui.spacing.sm),
        ],
      ],
    );
  }
}

class _PreviewStrip extends StatelessWidget {
  const _PreviewStrip({required this.part});

  final ProductColorPartDraft part;

  @override
  Widget build(BuildContext context) {
    final values = readPercentages(part);
    final fallback = Theme.of(context).dividerColor;
    return ClipRRect(
      borderRadius: context.ui.radius.lg,
      child: SizedBox(
        height: AppComponentSize.large.of(context),
        child: Row(
          children: [
            for (var i = 0; i < part.components.length; i++)
              Expanded(
                flex: values[i] < 1 ? 1 : values[i],
                child: _segment(
                  context,
                  _nameOf(part.components[i]),
                  values[i],
                  _colorOf(_hexOf(part.components[i])) ?? fallback,
                  _hexOf(part.components[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    String name,
    int percent,
    Color background,
    String? hex,
  ) {
    final label = name.isEmpty ? '$percent%' : '$name $percent%';
    return ColoredBox(
      color: background,
      child: percent >= 18
          ? Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: context.ui.spacing.xs,
                ),
                child: AppText.raw(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  type: AppTextType.labelSmall,
                  color: _textColorOn(context, hex),
                  weight: FontWeight.w600,
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
