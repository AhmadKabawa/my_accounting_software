import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_color_selector.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_facts.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_gallery.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_identity.dart';

/// Reusable, data-driven product preview.
///
/// It owns only view state (selected color and image). It reads no cubit, no
/// permission and no repository: everything arrives in [data], so the same card
/// can be reused wherever a product must be shown (details page, pickers, POS).
class ProductPreviewCard extends StatefulWidget {
  const ProductPreviewCard(
    this.data, {
    super.key,
    this.initialColorKey,
    this.onColorSelected,
    this.visualOnly = false,
  });

  final ProductPreviewData data;
  final String? initialColorKey;

  /// Reuse only the gallery, colors and sizes when the host owns identity.
  final bool visualOnly;

  /// Called with the selected color key, or null when the selection is cleared.
  final ValueChanged<String?>? onColorSelected;

  @override
  State<ProductPreviewCard> createState() => _ProductPreviewCardState();
}

class _ProductPreviewCardState extends State<ProductPreviewCard> {
  String? _colorKey;
  int _imageIndex = 0;

  @override
  void initState() {
    super.initState();
    _colorKey = _validKey(widget.initialColorKey);
  }

  @override
  void didUpdateWidget(covariant ProductPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final valid = _validKey(_colorKey);
    if (valid != _colorKey) {
      _colorKey = valid;
      _imageIndex = 0;
    }
    final count = _images.length;
    if (_imageIndex >= count) _imageIndex = count == 0 ? 0 : count - 1;
  }

  String? _validKey(String? key) =>
      widget.data.colors.any((color) => color.key == key) ? key : null;

  ProductPreviewColor? get _selectedColor {
    for (final color in widget.data.colors) {
      if (color.key == _colorKey) return color;
    }
    return null;
  }

  /// A selected color shows its own images; without any it falls back to the
  /// product images so the gallery is never empty by accident.
  List<ProductPreviewImage> get _images {
    final colorImages = _selectedColor?.images ?? const [];
    return colorImages.isNotEmpty ? colorImages : widget.data.productImages;
  }

  void _selectColor(ProductPreviewColor color) {
    final next = color.key == _colorKey ? null : color.key;
    setState(() {
      _colorKey = next;
      _imageIndex = 0;
    });
    widget.onColorSelected?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final completeness = data.completeness;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductPreviewGallery(
          images: _images,
          selectedIndex: _imageIndex,
          onSelected: (index) => setState(() => _imageIndex = index),
        ),
        if (!widget.visualOnly) ...[
          context.ui.spacing.gap(AppSpacing.lg),
          ProductPreviewIdentity(data),
          context.ui.spacing.gap(AppSpacing.lg),
          _Section(
            title: ProductPreviewKeys.priceTitle,
            child: ProductPreviewPriceRow(
              access: data.priceAccess,
              price: data.price,
            ),
          ),
        ],
        if (data.hasColorsSnapshot) ...[
          context.ui.spacing.gap(AppSpacing.lg),
          _Section(
            title: ProductPreviewKeys.colorsTitle,
            child: data.colors.isEmpty
                ? _Empty(ProductPreviewKeys.colorsEmpty)
                : ProductPreviewColorSelector(
                    colors: data.colors,
                    selectedKey: _colorKey,
                    onSelected: _selectColor,
                  ),
          ),
        ],
        if (data.hasSizesSnapshot) ...[
          context.ui.spacing.gap(AppSpacing.lg),
          _Section(
            title: ProductPreviewKeys.sizesTitle,
            child: data.sizeLabels.isEmpty
                ? _Empty(ProductPreviewKeys.sizesEmpty)
                : ProductPreviewSizes(data.sizeLabels),
          ),
        ],
        if (!widget.visualOnly &&
            (data.variantCount != null || data.barcodeCount != null)) ...[
          context.ui.spacing.gap(AppSpacing.lg),
          ProductPreviewCounters(
            variantCount: data.variantCount,
            barcodeCount: data.barcodeCount,
          ),
        ],
        if (!widget.visualOnly && completeness != null) ...[
          context.ui.spacing.gap(AppSpacing.lg),
          _Section(
            title: ProductPreviewKeys.completenessTitle,
            child: ProductPreviewCompletenessBar(completeness),
          ),
        ],
      ],
    );
    return widget.visualOnly
        ? content
        : AppCard(padding: AppSpacing.lg, child: content);
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final AppKey title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(
        title,
        type: AppTextType.labelMedium,
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
      context.ui.spacing.gap(AppSpacing.sm),
      child,
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final AppKey message;

  @override
  Widget build(BuildContext context) => AppText(
    message,
    type: AppTextType.bodySmall,
    color: context.ui.theme.colors.onSurfaceVariant,
  );
}
