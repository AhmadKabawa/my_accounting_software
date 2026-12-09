import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_upload_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_image_tiles.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

class ImagesBlock extends StatefulWidget {
  const ImagesBlock({
    super.key,
    required this.scope,
    required this.api,
    required this.cleanup,
  });

  final ProductDetailsScope scope;
  final IApiClient api;
  final ProductStorageCleanup cleanup;

  @override
  State<ImagesBlock> createState() => _ImagesBlockState();
}

class _ImagesBlockState extends State<ImagesBlock> {
  late final ProductImagesSection _productImages;
  late final ProductColorImagesSection _colorImages;
  late final ProductPreviewSnapshotStore _snapshots;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  List<Map<String, Object?>> _colors = const [];
  int _productAddRevision = 0;
  final Map<int, int> _colorAddRevisions = {};
  List<int> _loadedColorIds = const [];

  @override
  void initState() {
    super.initState();
    final productId = widget.scope.productId;
    if (productId == null) {
      throw StateError('Product images require a persisted product ID');
    }
    _productImages = widget.scope.ensure(
          ProductSectionKey.productImages,
          () => ProductImagesSection(
            productId: productId,
            api: widget.api,
            cleanup: widget.cleanup,
          ),
        ) as ProductImagesSection;
    _colorImages = widget.scope.ensure(
          ProductSectionKey.colorImages,
          () => ProductColorImagesSection(
            productId: productId,
            api: widget.api,
            cleanup: widget.cleanup,
          ),
        ) as ProductColorImagesSection;
    _snapshots = context.read<ProductPreviewSnapshotStore>();
    final latest = _snapshots.latest<ColorsPreviewSlice>();
    if (latest != null) _applyColors(latest);
    _previewSubscription = _snapshots.stream.listen((slice) {
      if (slice is ColorsPreviewSlice) _applyColors(slice);
    });
    if (_productImages.loading) unawaited(_productImages.load());
    if (latest == null) {
      unawaited(_colorImages.loadForColors(const []));
    }
    _productImages.addListener(_publishImagesPreview);
    _colorImages.addListener(_publishImagesPreview);
    _publishImagesPreview();
  }

  void _applyColors(ColorsPreviewSlice slice) {
    final values = slice.values
        .map((value) => Map<String, Object?>.from(value))
        .toList(growable: false);
    final ids = <int>[];
    for (final color in values) {
      final key = color['key'];
      final id = color['id'];
      if (key is String &&
          key.startsWith('id:') &&
          id is int &&
          id > 0) {
        ids.add(id);
      }
    }
    final nextIds = ids.toSet().toList()..sort();
    final changed = !_sameIds(_loadedColorIds, nextIds);
    _colors = values;
    if (mounted) setState(() {});
    if (changed || _colorImages.loading) {
      _loadedColorIds = List.unmodifiable(nextIds);
      unawaited(_colorImages.loadForColors(nextIds));
    }
  }

  bool _sameIds(List<int> left, List<int> right) =>
      left.length == right.length &&
      left.asMap().entries.every((entry) => entry.value == right[entry.key]);

  void _publishImagesPreview() {
    final values = <Map<String, Object?>>[
      for (final image in _productImages.visibleImages)
        {
          'kind': 'product',
          'id': image.id,
          'temp_id': image.tempId,
          'product_color_id': null,
          'image_url': image.storagePath,
          'image_type': image.imageType,
          'alt_text': image.altText,
          'is_primary': image.isPrimary,
          'sort_order': image.sortOrder,
        },
      for (final image in _colorImages.visibleImages)
        {
          'kind': 'color',
          'id': image.id,
          'temp_id': image.tempId,
          'product_color_id': image.productColorId,
          'image_url': image.storagePath,
          'image_type': image.imageType,
          'alt_text': image.altText,
          'is_primary': image.isPrimary,
          'sort_order': image.sortOrder,
        },
    ];
    widget.scope.previewHub?.publish(ImagesPreviewSlice(values));
  }

  @override
  void dispose() {
    _previewSubscription?.cancel();
    _productImages.removeListener(_publishImagesPreview);
    _colorImages.removeListener(_publishImagesPreview);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = widget.scope.canManage && !widget.scope.readOnly;
    return AnimatedBuilder(
      animation: Listenable.merge([_productImages, _colorImages]),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductImagesKeys.productImagesTitle, type: AppTextType.titleMedium),
          SizedBox(height: AppSpacing.smMd.of(context)),
          _buildProductImages(canManage),
          SizedBox(height: AppSpacing.lg.of(context)),
          AppText(ProductImagesKeys.colorImagesTitle, type: AppTextType.titleMedium),
          SizedBox(height: AppSpacing.smMd.of(context)),
          _buildColorImages(canManage),
        ],
      ),
    );
  }

  Widget _buildProductImages(bool canManage) {
    if (_productImages.loading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (_productImages.failed) {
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
              onPressed: _productImages.load,
            ),
          ),
        ],
      );
    }
    final images = _productImages.visibleImages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_productImages.cleanupFailed) ...[
          const InlineBanner(messageKey: ProductImagesKeys.cleanupFailed, variant: InlineBannerVariant.error),
          Align(alignment: AlignmentDirectional.centerStart, child: AppButton(ProductImagesKeys.retryCleanup, variant: AppButtonVariant.text, onPressed: _productImages.retryPendingCleanup)),
          SizedBox(height: AppSpacing.sm.of(context)),
        ],
        LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1200
            ? 3
            : constraints.maxWidth >= 600
                ? 2
                : 1;
        final gap = 16.0;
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
                  section: _productImages,
                  canManage: canManage,
                  index: index,
                  count: images.length,
                ),
              ),
            if (canManage)
              SizedBox(
                width: width,
                child: AppImageUploadField(
                  key: ValueKey('product-image-add-$_productAddRevision'),
                  value: null,
                  onChanged: (url) {
                    if (url == null) return;
                    _productImages.addImage(url);
                    setState(() => _productAddRevision++);
                  },
                  label: ProductImagesKeys.imageLabel.tr(context: context),
                  policy: productImagePolicy,
                  uploader: (image) => _productImages.uploadImage(image),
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
                titleKey: ProductImagesKeys.noProductImages,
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

  Widget _buildColorImages(bool canManage) {
    final persistedColorRows = _colors.where((color) {
      final key = color['key'];
      return key is String && key.startsWith('id:') && color['id'] is int;
    }).toList(growable: false);
    final temporaryColorRows = _colors.where((color) {
      final key = color['key'];
      return key is String && key.startsWith('temp:');
    }).toList(growable: false);

    if (_colorImages.loading && _colors.isNotEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (_colorImages.failed) {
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
              onPressed: () => _colorImages.loadForColors(_loadedColorIds),
            ),
          ),
        ],
      );
    }
    if (_colors.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_colorImages.cleanupFailed) ...[
            const InlineBanner(messageKey: ProductImagesKeys.cleanupFailed, variant: InlineBannerVariant.error),
            Align(alignment: AlignmentDirectional.centerStart, child: AppButton(ProductImagesKeys.retryCleanup, variant: AppButtonVariant.text, onPressed: _colorImages.retryPendingCleanup)),
          ],
          const AppEmptyState(
            icon: AppIcons.brokenImage,
            titleKey: ProductImagesKeys.noSavedColors,
            descriptionKey: ProductImagesKeys.saveProductFirst,
            compact: true,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_colorImages.cleanupFailed) ...[
          const InlineBanner(messageKey: ProductImagesKeys.cleanupFailed, variant: InlineBannerVariant.error),
          Align(alignment: AlignmentDirectional.centerStart, child: AppButton(ProductImagesKeys.retryCleanup, variant: AppButtonVariant.text, onPressed: _colorImages.retryPendingCleanup)),
          SizedBox(height: AppSpacing.sm.of(context)),
        ],
        for (final color in persistedColorRows) ...[
          ColorImageGroup(
            color: color,
            section: _colorImages,
            canManage: canManage,
            addRevision: _colorAddRevisions[_asInt(color['id'])] ?? 0,
            onAdded: (id) => setState(
              () => _colorAddRevisions[id] = (_colorAddRevisions[id] ?? 0) + 1,
            ),
          ),
          SizedBox(height: AppSpacing.md.of(context)),
        ],
        for (final color in temporaryColorRows) ...[
          AppText.raw('${color['name'] ?? ''}', type: AppTextType.titleSmall),
          SizedBox(height: AppSpacing.sm.of(context)),
          const InlineBanner(
            messageKey: ProductImagesKeys.saveProductFirst,
            variant: InlineBannerVariant.info,
          ),
          SizedBox(height: AppSpacing.md.of(context)),
        ],
        if (persistedColorRows.isEmpty && temporaryColorRows.isEmpty)
          const AppEmptyState(
            icon: AppIcons.brokenImage,
            titleKey: ProductImagesKeys.noSavedColors,
            descriptionKey: ProductImagesKeys.saveProductFirst,
            compact: true,
          ),
      ],
    );
  }

  int _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
}

