import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_upload_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';

class ColorImageGroup extends StatelessWidget {
  const ColorImageGroup({
    required this.color,
    required this.section,
    required this.canManage,
    required this.addRevision,
    required this.onAdded,
  });

  final Map<String, Object?> color;
  final ProductColorImagesSection section;
  final bool canManage;
  final int addRevision;
  final ValueChanged<int> onAdded;

  @override
  Widget build(BuildContext context) {
    final id = color['id'] as int;
    final name = '${color['name'] ?? ''}';
    final images = section.visibleImages
        .where((image) => image.productColorId == id)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(name, type: AppTextType.titleSmall),
        SizedBox(height: AppSpacing.sm.of(context)),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1200
                ? 3
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;
            final gap = AppSpacing.md.of(context);
            final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var index = 0; index < images.length; index++)
                  SizedBox(
                    width: width,
                    child: ProductImageTile(
                      key: ValueKey(images[index].key),
                      image: images[index],
                      section: section,
                      canManage: canManage,
                      index: index,
                      count: images.length,
                      productColorId: id,
                    ),
                  ),
                if (canManage)
                  SizedBox(
                    width: width,
                    child: AppImageUploadField(
                      key: ValueKey('color-image-add-$id-$addRevision'),
                      value: null,
                      onChanged: (url) {
                        if (url == null) return;
                        section.addImage(url, productColorId: id);
                        onAdded(id);
                      },
                      label: ProductImagesKeys.imageLabel.tr(context: context),
                      policy: productImagePolicy,
                      uploader: (image) =>
                          section.uploadImage(image, productColorId: id),
                      labels: const AppImageUploadFieldLabels(
                        sectionTitle: ProductImagesKeys.imageLabel,
                        upload: ProductImagesKeys.uploadImage,
                        replace: ProductImagesKeys.replaceImage,
                        remove: ProductImagesKeys.removeImage,
                        dropHint: ProductImagesKeys.dropHint,
                      ),
                      previewSize: AppLogoSize.large,
                    ),
                  ),
                if (images.isEmpty && !canManage)
                  const AppEmptyState(
                    icon: AppIcons.brokenImage,
                    titleKey: ProductImagesKeys.noColorImages,
                    descriptionKey: ProductImagesKeys.imagesDescription,
                    compact: true,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class ProductImageTile extends StatefulWidget {
  const ProductImageTile({
    super.key,
    required this.image,
    required this.section,
    required this.canManage,
    required this.index,
    required this.count,
    this.productColorId,
  });

  final ProductImageEntry image;
  final ProductImagesSectionBase section;
  final bool canManage;
  final int index;
  final int count;
  final int? productColorId;

  @override
  State<ProductImageTile> createState() => _ProductImageTileState();
}

class _ProductImageTileState extends State<ProductImageTile> {
  late final TextEditingController _altText;

  @override
  void initState() {
    super.initState();
    _altText = TextEditingController(text: widget.image.altText ?? '');
  }

  @override
  void didUpdateWidget(covariant ProductImageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image.altText != widget.image.altText &&
        _altText.text != (widget.image.altText ?? '')) {
      _altText.value = TextEditingValue(
        text: widget.image.altText ?? '',
        selection: TextSelection.collapsed(
          offset: (widget.image.altText ?? '').length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _altText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    if (!widget.canManage) {
      return AppImage.network(
        image.publicUrl,
        width: double.infinity,
        height: AppComponentSize.cardHeight.of(context),
        fit: BoxFit.contain,
        semanticsLabel: image.altText,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppImageUploadField(
          value: image.publicUrl,
          onChanged: (url) {
            if (url == null) {
              widget.section.removeImage(image);
            } else {
              widget.section.replaceImage(
                image,
                url,
                productColorId: widget.productColorId,
              );
            }
          },
          label: ProductImagesKeys.imageLabel.tr(context: context),
          policy: productImagePolicy,
          uploader: (upload) => widget.section.uploadImage(
            upload,
            productColorId: widget.productColorId,
          ),
          labels: const AppImageUploadFieldLabels(
            sectionTitle: ProductImagesKeys.imageLabel,
            upload: ProductImagesKeys.uploadImage,
            replace: ProductImagesKeys.replaceImage,
            remove: ProductImagesKeys.removeImage,
            dropHint: ProductImagesKeys.dropHint,
          ),
          previewSize: AppLogoSize.large,
        ),
        SizedBox(height: AppSpacing.sm.of(context)),
        AppTextField(
          controller: _altText,
          labelKey: ProductImagesKeys.altText,
          onChanged: (value) => widget.section.updateAltText(image, value),
        ),
        SizedBox(height: AppSpacing.sm.of(context)),
        AppDropdownMenu(
          anchorBuilder: (context, toggle, open) => AppButton(
            _imageTypeKey(image.imageType),
            onPressed: toggle,
            variant: AppButtonVariant.outlined,
            expand: true,
          ),
          children: [
            for (final type in const ['front', 'back', 'detail', 'fabric', 'other'])
              AppDropdownItem(
                label: _imageTypeKey(type),
                selected: image.imageType == type,
                onPressed: () => widget.section.updateImageType(image, type),
              ),
          ],
        ),
        SizedBox(height: AppSpacing.sm.of(context)),
        Wrap(
          spacing: AppSpacing.sm.of(context),
          runSpacing: AppSpacing.sm.of(context),
          children: [
            AppButton(
              image.isPrimary
                  ? ProductImagesKeys.primaryImage
                  : ProductImagesKeys.setPrimary,
              onPressed: image.isPrimary
                  ? null
                  : () => widget.section.setPrimary(image),
              variant: image.isPrimary
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.outlined,
            ),
            AppButton(
              ProductImagesKeys.moveUp,
              onPressed: widget.index == 0
                  ? null
                  : () => widget.section.moveImage(image, -1),
              variant: AppButtonVariant.text,
            ),
            AppButton(
              ProductImagesKeys.moveDown,
              onPressed: widget.index == widget.count - 1
                  ? null
                  : () => widget.section.moveImage(image, 1),
              variant: AppButtonVariant.text,
            ),
          ],
        ),
      ],
    );
  }

  ProductImagesKeys _imageTypeKey(String type) => switch (type) {
    'front' => ProductImagesKeys.typeFront,
    'back' => ProductImagesKeys.typeBack,
    'detail' => ProductImagesKeys.typeDetail,
    'fabric' => ProductImagesKeys.typeFabric,
    _ => ProductImagesKeys.typeOther,
  };
}
