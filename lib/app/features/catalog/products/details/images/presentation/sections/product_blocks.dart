import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_color_images_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/images_preview_sync.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/sections/product_images_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';

class ImagesBlock extends StatefulWidget {
  const ImagesBlock({
    super.key,
    required this.scope,
    required this.repository,
    required this.cleanup,
  });

  final ProductDetailsScope scope;
  final ProductImagesRepository repository;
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
  List<int> _loadedColorIds = const [];

  @override
  void initState() {
    super.initState();
    final productId = widget.scope.productId;
    if (productId == null) {
      throw StateError('Product images require a persisted product ID');
    }
    _productImages =
        widget.scope.ensure(
              ProductSectionKey.productImages,
              () => ProductImagesSection(
                productId: productId,
                repository: widget.repository,
                cleanup: widget.cleanup,
              ),
            )
            as ProductImagesSection;
    _colorImages =
        widget.scope.ensure(
              ProductSectionKey.colorImages,
              () => ProductColorImagesSection(
                productId: productId,
                repository: widget.repository,
                cleanup: widget.cleanup,
              ),
            )
            as ProductColorImagesSection;

    _snapshots = context.read<ProductPreviewSnapshotStore>();
    final latest = _snapshots.latest<ColorsPreviewSlice>();
    if (latest != null) _applyColors(latest);
    _previewSubscription = _snapshots.stream.listen((slice) {
      if (slice is ColorsPreviewSlice) _applyColors(slice);
    });

    // Keep the block usable when mounted outside the shell preloader (tests
    // and isolated previews). The section-level in-flight dedupe makes these
    // fallback calls safe when the page preloader already started them.
    if (!_productImages.hasLoaded && !_productImages.isLoadInProgress) {
      unawaited(_productImages.load());
    }
    if (latest == null) unawaited(_colorImages.loadForColors(const []));
  }

  void _applyColors(ColorsPreviewSlice slice) {
    final values = slice.values
        .map((value) => Map<String, Object?>.from(value))
        .toList(growable: false);
    final nextIds = productColorIdsFromPreview(slice);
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

  @override
  void dispose() {
    _previewSubscription?.cancel();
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
            colorSection: _colorImages,
            colors: _colors,
            canManage: canManage,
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
            onSave: widget.scope.onSave,
          ),
        ],
      ),
    );
  }
}
