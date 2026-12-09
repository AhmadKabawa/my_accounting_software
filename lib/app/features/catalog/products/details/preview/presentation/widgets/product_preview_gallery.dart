import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/extensions/app_saas_colors.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';

/// Main image with a thumbnail strip. Stateless: the owner keeps the index.
class ProductPreviewGallery extends StatelessWidget {
  const ProductPreviewGallery({
    super.key,
    required this.images,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ProductPreviewImage> images;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const _GalleryEmpty();
    final index = selectedIndex.clamp(0, images.length - 1).toInt();
    final current = images[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : AppComponentSize.cardWidth.of(context);
            return _ImageFrame(
              size: size,
              child: _PreviewImage(image: current, size: size),
            );
          },
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: AppText(
                _typeKey(current.type),
                type: AppTextType.labelSmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: AppText.raw(
                '${index + 1} / ${images.length}',
                type: AppTextType.labelSmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        if (images.length > 1) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          _Thumbnails(
            images: images,
            selectedIndex: index,
            onSelected: onSelected,
          ),
        ],
      ],
    );
  }

  static AppKey _typeKey(ProductPreviewImageType type) => switch (type) {
    ProductPreviewImageType.front => ProductPreviewKeys.imageTypeFront,
    ProductPreviewImageType.back => ProductPreviewKeys.imageTypeBack,
    ProductPreviewImageType.detail => ProductPreviewKeys.imageTypeDetail,
    ProductPreviewImageType.fabric => ProductPreviewKeys.imageTypeFabric,
    ProductPreviewImageType.other => ProductPreviewKeys.imageTypeOther,
  };
}

class _ImageFrame extends StatelessWidget {
  const _ImageFrame({
    required this.size,
    required this.child,
    this.selected = false,
  });

  final double size;
  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final radius = AppRadius.lg.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color:
            Theme.of(context).extension<AppSaasColors>()?.imageSurface ??
            context.ui.theme.colors.surface,
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: (selected ? AppBorderWidth.thick : AppBorderWidth.thin).of(
            context,
          ),
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: child,
      ),
    );
  }
}

class _PreviewImage extends StatelessWidget {
  const _PreviewImage({required this.image, required this.size});

  final ProductPreviewImage image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox.square(
      dimension: size,
      child: Center(child: AppIcon(AppIcons.image, size: AppIconSize.lg)),
    );
    final url = image.url?.trim();
    final uri = url == null ? null : Uri.tryParse(url);
    final isDisplayable =
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.hasAuthority;
    if (url == null || !isDisplayable) return fallback;
    return AppImage.square(
      url,
      key: ValueKey(url),
      size: size,
      semanticsLabel:
          image.altText ?? ProductsKeys.imageAlt.tr(context: context),
      errorWidget: fallback,
    );
  }
}

class _Thumbnails extends StatelessWidget {
  const _Thumbnails({
    required this.images,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ProductPreviewImage> images;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final size = AppComponentSize.xLarge.of(context);
    final radius = BorderRadius.circular(AppRadius.lg.of(context));
    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, _) =>
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
        itemBuilder: (context, index) => Semantics(
          button: true,
          selected: index == selectedIndex,
          label:
              images[index].altText ?? ProductsKeys.imageAlt.tr(context: context),
          excludeSemantics: true,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onSelected(index),
            child: _ImageFrame(
              size: size,
              selected: index == selectedIndex,
              child: _PreviewImage(image: images[index], size: size),
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryEmpty extends StatelessWidget {
  const _GalleryEmpty();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : AppComponentSize.cardWidth.of(context);
      return _ImageFrame(
        size: size,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                AppIcons.image,
                size: AppIconSize.lg,
                tone: AppIconTone.neutral,
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              AppText(
                ProductPreviewKeys.imagesEmpty,
                type: AppTextType.bodySmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      );
    },
  );
}
