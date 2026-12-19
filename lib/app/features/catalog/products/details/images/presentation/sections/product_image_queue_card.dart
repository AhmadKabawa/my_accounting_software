import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';

class QueuedProductImage {
  QueuedProductImage(this.file);

  final PickedImage file;
  int? colorId;
  String imageType = 'other';
  bool uploading = false;
  bool failed = false;
}

class ProductImageQueueCard extends StatelessWidget {
  const ProductImageQueueCard({
    super.key,
    required this.queued,
    required this.savedColors,
    required this.onColorChanged,
    required this.onTypeChanged,
    required this.onRemove,
    required this.onUpload,
  });

  final QueuedProductImage queued;
  final List<Map<String, Object?>> savedColors;
  final ValueChanged<int?> onColorChanged;
  final ValueChanged<String> onTypeChanged;
  final VoidCallback onRemove;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: AppSpacing.sm.of(context)),
    child: AppCard(
      padding: AppSpacing.smMd,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppImage.memory(
                queued.file.bytes,
                width: AppComponentSize.logoPreview.of(context),
                height: AppComponentSize.logoPreview.of(context),
                shape: AppImageShape.rounded,
              ),
              SizedBox(width: AppSpacing.md.of(context)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(
                      queued.file.fileName,
                      type: AppTextType.titleSmall,
                    ),
                    SizedBox(height: AppSpacing.xs.of(context)),
                    AppDropdownMenu(
                      anchorBuilder: (context, toggle, open) => AppButton.raw(
                        _colorLabel(context),
                        onPressed: toggle,
                        variant: AppButtonVariant.outlined,
                        expand: true,
                      ),
                      children: [
                        AppDropdownItem.raw(
                          label: ProductImagesKeys.wholeProduct.tr(
                            context: context,
                          ),
                          selected: queued.colorId == null,
                          onPressed: () => onColorChanged(null),
                        ),
                        for (final color in savedColors)
                          AppDropdownItem.raw(
                            label: '${color['name'] ?? ''}',
                            selected: queued.colorId == color['id'],
                            onPressed: () => onColorChanged(color['id'] as int),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm.of(context)),
          AppDropdownMenu(
            anchorBuilder: (context, toggle, open) => AppButton.raw(
              _imageTypeKey(queued.imageType).tr(context: context),
              onPressed: toggle,
              variant: AppButtonVariant.outlined,
              expand: true,
            ),
            children: [
              for (final type in const [
                'front',
                'back',
                'detail',
                'fabric',
                'other',
              ])
                AppDropdownItem.raw(
                  label: _imageTypeKey(type).tr(context: context),
                  selected: queued.imageType == type,
                  onPressed: () => onTypeChanged(type),
                ),
            ],
          ),
          if (queued.failed) ...[
            SizedBox(height: AppSpacing.xs.of(context)),
            const InlineBanner(
              messageKey: ProductImagesKeys.uploadFailed,
              variant: InlineBannerVariant.error,
            ),
          ],
          SizedBox(height: AppSpacing.sm.of(context)),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm.of(context),
            runSpacing: AppSpacing.sm.of(context),
            children: [
              AppButton(
                ProductImagesKeys.removeImage,
                variant: AppButtonVariant.text,
                onPressed: queued.uploading ? null : onRemove,
              ),
              AppButton(
                ProductImagesKeys.addThisImage,
                onPressed: queued.uploading ? null : onUpload,
                isLoading: queued.uploading,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  String _colorLabel(BuildContext context) {
    if (queued.colorId == null) {
      return ProductImagesKeys.wholeProduct.tr(context: context);
    }
    for (final color in savedColors) {
      if (color['id'] == queued.colorId) return '${color['name'] ?? ''}';
    }
    return ProductImagesKeys.assignTo.tr(context: context);
  }

  ProductImagesKeys _imageTypeKey(String type) => switch (type) {
    'front' => ProductImagesKeys.typeFront,
    'back' => ProductImagesKeys.typeBack,
    'detail' => ProductImagesKeys.typeDetail,
    'fabric' => ProductImagesKeys.typeFabric,
    _ => ProductImagesKeys.typeOther,
  };
}
