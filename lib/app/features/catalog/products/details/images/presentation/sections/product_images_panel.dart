import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_batch_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_queue_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_tile.dart';

class ProductImagesPanel extends StatefulWidget {
  const ProductImagesPanel({
    super.key,
    required this.section,
    required this.colorSection,
    required this.colors,
    required this.canManage,
  });

  final ProductImagesSection section;
  final ProductColorImagesSection colorSection;
  final List<Map<String, Object?>> colors;
  final bool canManage;

  @override
  State<ProductImagesPanel> createState() => _ProductImagesPanelState();
}

class QueuedProductImage {
  QueuedProductImage(this.file);

  final PickedImage file;
  int? colorId;
  String imageType = 'other';
  bool uploading = false;
  bool failed = false;
}

class _ProductImagesPanelState extends State<ProductImagesPanel> {
  final List<QueuedProductImage> _queue = [];

  List<Map<String, Object?>> get _savedColors => widget.colors.where((color) {
    final key = color['key'];
    return key is String && key.startsWith('id:') && color['id'] is int;
  }).toList(growable: false);

  void _queueFiles(List<PickedImage> files) {
    if (!widget.canManage || files.isEmpty) return;
    setState(() {
      for (final file in files) {
        _queue.add(QueuedProductImage(file));
      }
    });
  }

  Future<void> _upload(QueuedProductImage queued) async {
    if (queued.uploading) return;
    setState(() {
      queued.uploading = true;
      queued.failed = false;
    });

    final isColorImage = queued.colorId != null;
    final target = isColorImage ? widget.colorSection : widget.section;
    final result = await target.uploadImage(
      ImageUpload(
        bytes: queued.file.bytes,
        fileName: queued.file.fileName,
        mimeType: queued.file.mimeType,
      ),
      productColorId: queued.colorId,
    );

    if (!mounted) return;
    result.fold(
      (_) {
        setState(() {
          queued.uploading = false;
          queued.failed = true;
        });
      },
      (url) {
        target.addImage(url, productColorId: queued.colorId);
        final added = target.images.last;
        target.updateImageType(added, queued.imageType);
        setState(() => _queue.remove(queued));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.section.loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (widget.section.failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: ProductImagesKeys.loadFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductImagesKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: widget.section.load,
            ),
          ),
        ],
      );
    }

    final images = widget.section.visibleImages;
    final batchPicker = AppImageBatchPicker(
      titleLabel: ProductImagesKeys.batchDropTitle,
      hintLabel: ProductImagesKeys.batchDropHint,
      chooseLabel: ProductImagesKeys.chooseImages,
      errorLabel: ProductImagesKeys.uploadFailed,
      onImagesSelected: _queueFiles,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.section.cleanupFailed || widget.colorSection.cleanupFailed) ...[
          const InlineBanner(
            messageKey: ProductImagesKeys.cleanupFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductImagesKeys.retryCleanup,
              variant: AppButtonVariant.text,
              onPressed: () async {
                await widget.section.retryPendingCleanup();
                await widget.colorSection.retryPendingCleanup();
              },
            ),
          ),
          SizedBox(height: AppSpacing.sm.of(context)),
        ],
        if (widget.canManage) batchPicker,
        if (_queue.isNotEmpty) ...[
          SizedBox(height: AppSpacing.md.of(context)),
          Row(
            children: [
              Expanded(
                child: AppText(
                  ProductImagesKeys.queuedImages,
                  type: AppTextType.titleSmall,
                ),
              ),
              AppText.raw(
                '${_queue.length}',
                type: AppTextType.bodySmall,
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm.of(context)),
          for (final queued in List<QueuedProductImage>.of(_queue))
            ProductImageQueueCard(
              queued: queued,
              savedColors: _savedColors,
              onColorChanged: (id) => setState(() => queued.colorId = id),
              onTypeChanged: (type) => setState(() => queued.imageType = type),
              onRemove: () => setState(() => _queue.remove(queued)),
              onUpload: () => _upload(queued),
            ),
        SizedBox(height: AppSpacing.md.of(context)),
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
                      section: widget.section,
                      canManage: widget.canManage,
                      index: index,
                      count: images.length,
                    ),
                  ),
                if (images.isEmpty && !widget.canManage)
                  SizedBox(
                    width: width,
                    child: AppEmptyState(
                      icon: AppIcons.brokenImage,
                      titleKey: ProductImagesKeys.noProductImages,
                      descriptionKey: ProductImagesKeys.imagesDescription,
                      compact: true,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  String _colorLabel(BuildContext context, int? colorId) {
    if (colorId == null) {
      return ProductImagesKeys.wholeProduct.tr(context: context);
    }
    for (final color in _savedColors) {
      if (color['id'] == colorId) return '${color['name'] ?? ''}';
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
