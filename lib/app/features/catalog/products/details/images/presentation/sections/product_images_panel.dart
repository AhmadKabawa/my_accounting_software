import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/file_drop/file_drop_target.dart';
import 'package:accounting_software/app/core/platform/image_picker/file_picker_image_picker.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dashed_border/app_dashed_border.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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

class _QueuedImage {
  _QueuedImage(this.file);

  final PickedImage file;
  int? colorId;
  String imageType = 'other';
  bool uploading = false;
  bool failed = false;
}

class _ProductImagesPanelState extends State<ProductImagesPanel> {
  final MultiImagePickerPort _picker = const FilePickerImagePicker();
  final List<_QueuedImage> _queue = [];
  bool _hovering = false;

  List<Map<String, Object?>> get _savedColors => widget.colors.where((color) {
    final key = color['key'];
    return key is String && key.startsWith('id:') && color['id'] is int;
  }).toList(growable: false);

  void _queueFiles(List<PickedImage> files) {
    if (!widget.canManage || files.isEmpty) return;
    setState(() {
      for (final file in files) {
        _queue.add(_QueuedImage(file));
      }
    });
  }

  Future<void> _pickImages() async {
    try {
      final files = await _picker.pickImages();
      if (mounted) _queueFiles(files);
    } catch (_) {
      if (mounted) {
        setState(() {
          if (_queue.isNotEmpty) _queue.last.failed = true;
        });
      }
    }
  }

  Future<void> _upload(_QueuedImage queued) async {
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
    final colors = context.ui.theme.colors;
    final radius = AppRadius.md.circular(context);
    final dropZone = AppDashedBorder(
      color: _hovering ? colors.primary : colors.outline,
      fill: _hovering
          ? colors.primary.withValues(alpha: 0.08)
          : colors.surfaceContainerLow,
      borderRadius: radius,
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg.of(context)),
        child: Column(
          children: [
            AppText(ProductImagesKeys.batchDropTitle, type: AppTextType.titleSmall),
            SizedBox(height: AppSpacing.xs.of(context)),
            AppText(ProductImagesKeys.batchDropHint, type: AppTextType.bodySmall),
            SizedBox(height: AppSpacing.md.of(context)),
            AppButton(
              ProductImagesKeys.chooseImages,
              onPressed: widget.canManage ? _pickImages : null,
              variant: AppButtonVariant.outlined,
            ),
            SizedBox(height: AppSpacing.xs.of(context)),
            AppText.raw(
              'JPEG · PNG · WebP · 5 MB',
              type: AppTextType.bodySmall,
            ),
          ],
        ),
      ),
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
        if (widget.canManage)
          PlatformCapabilities.supportsFileDrop
              ? FileDropTarget(
                  onFilesDropped: (files) async => _queueFiles(files),
                  onHover: (hovering) {
                    if (mounted && _hovering != hovering) {
                      setState(() => _hovering = hovering);
                    }
                  },
                  child: dropZone,
                )
              : dropZone,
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
          for (final queued in List<_QueuedImage>.of(_queue))
            Padding(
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
                          width: 88,
                          height: 88,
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
                                  _colorLabel(context, queued.colorId),
                                  onPressed: toggle,
                                  variant: AppButtonVariant.outlined,
                                  expand: true,
                                ),
                                children: [
                                  AppDropdownItem(
                                    label: ProductImagesKeys.wholeProduct.tr(context: context),
                                    selected: queued.colorId == null,
                                    onPressed: () => setState(() => queued.colorId = null),
                                  ),
                                  for (final color in _savedColors)
                                    AppDropdownItem.raw(
                                      label: '${color['name'] ?? ''}',
                                      selected: queued.colorId == color['id'],
                                      onPressed: () => setState(
                                        () => queued.colorId = color['id'] as int,
                                      ),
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
                        for (final type in const ['front', 'back', 'detail', 'fabric', 'other'])
                          AppDropdownItem(
                            label: _imageTypeKey(type).tr(context: context),
                            selected: queued.imageType == type,
                            onPressed: () => setState(() => queued.imageType = type),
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
                      children: [
                        AppButton(
                          ProductImagesKeys.removeImage,
                          variant: AppButtonVariant.text,
                          onPressed: queued.uploading
                              ? null
                              : () => setState(() => _queue.remove(queued)),
                        ),
                        AppButton(
                          ProductImagesKeys.addThisImage,
                          onPressed: queued.uploading ? null : () => _upload(queued),
                          isLoading: queued.uploading,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
        SizedBox(height: AppSpacing.md.of(context)),
        if (images.isNotEmpty)
          AppText(ProductImagesKeys.productImagesTitle, type: AppTextType.titleSmall),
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
                  const SizedBox(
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
