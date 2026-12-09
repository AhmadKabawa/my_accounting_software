import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_color_images_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_images_panel.dart';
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
    if (latest == null) unawaited(_colorImages.loadForColors(const []));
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
      if (key is String && key.startsWith('id:') && id is int && id > 0) {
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
    final issues = _productImages.validate();
    final complete =
        !_productImages.loading && !_productImages.failed && issues.isEmpty;
    widget.scope.previewHub?.publish(
      StepStatusSlice(
        7,
        complete,
        complete ? 0 : issues.isEmpty ? 1 : issues.length,
        source: 'p9',
      ),
    );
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
          AppText(
            ProductImagesKeys.productImagesTitle,
            type: AppTextType.titleMedium,
          ),
          SizedBox(height: AppSpacing.smMd.of(context)),
          ProductImagesPanel(
            section: _productImages,
            canManage: canManage,
            addRevision: _productAddRevision,
            onAdded: () => setState(() => _productAddRevision++),
          ),
          SizedBox(height: AppSpacing.lg.of(context)),
          AppText(
            ProductImagesKeys.colorImagesTitle,
            type: AppTextType.titleMedium,
          ),
          SizedBox(height: AppSpacing.smMd.of(context)),
          ProductColorImagesPanel(
            colors: _colors,
            section: _colorImages,
            canManage: canManage,
            loadedColorIds: _loadedColorIds,
            addRevisions: _colorAddRevisions,
            onAdded: (id) => setState(
              () => _colorAddRevisions[id] = (_colorAddRevisions[id] ?? 0) + 1,
            ),
          ),
        ],
      ),
    );
  }
}
