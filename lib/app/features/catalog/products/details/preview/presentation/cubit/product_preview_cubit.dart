import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/mapper/product_preview_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

class ProductPreviewCubitParams {
  const ProductPreviewCubitParams({
    required this.snapshots,
    required this.productStatus,
    this.fallbackVariantCount,
    this.primaryImagePath,
  });

  final ProductPreviewSnapshotStore snapshots;
  final ProductStatus productStatus;
  final int? fallbackVariantCount;
  final String? primaryImagePath;
}

/// Binds page-scoped preview snapshots to the reusable preview card.
class ProductPreviewCubit extends Cubit<ProductPreviewState> {
  ProductPreviewCubit({
    required ProductPreviewCubitParams params,
    required AccessCubit accessCubit,
  }) : _snapshots = params.snapshots,
       _accessCubit = accessCubit,
       _productStatus = params.productStatus,
       _fallbackVariantCount = params.fallbackVariantCount,
       _primaryImagePath = params.primaryImagePath,
       super(const ProductPreviewState()) {
    _identity = _snapshots.latest<IdentityPreviewSlice>();
    _colors = _snapshots.latest<ColorsPreviewSlice>();
    _sizes = _snapshots.latest<SizesPreviewSlice>();
    _variants = _snapshots.latest<VariantsPreviewSlice>();
    _images = _snapshots.latest<ImagesPreviewSlice>();
    _barcodes = _snapshots.latest<BarcodesPreviewSlice>();
    _stepStatuses = _snapshots.stepStatuses;
    _hasSnapshot = _identity != null ||
        _colors != null ||
        _sizes != null ||
        _variants != null ||
        _images != null ||
        _barcodes != null ||
        _stepStatuses.isNotEmpty;
    _snapshotSubscription = _snapshots.stream.listen(_onSlice);
    _accessSubscription = _accessCubit.stream.listen((_) => _emitPreview());
    _emitPreview();
  }

  final ProductPreviewSnapshotStore _snapshots;
  final AccessCubit _accessCubit;
  final ProductStatus _productStatus;
  final int? _fallbackVariantCount;
  final String? _primaryImagePath;
  StreamSubscription<ProductPreviewSlice>? _snapshotSubscription;
  StreamSubscription<AccessState>? _accessSubscription;

  IdentityPreviewSlice? _identity;
  ColorsPreviewSlice? _colors;
  SizesPreviewSlice? _sizes;
  VariantsPreviewSlice? _variants;
  ImagesPreviewSlice? _images;
  BarcodesPreviewSlice? _barcodes;
  List<StepStatusSlice> _stepStatuses = const [];
  bool _hasSnapshot = false;

  void _onSlice(ProductPreviewSlice slice) {
    switch (slice) {
      case IdentityPreviewSlice():
        _identity = slice;
      case ColorsPreviewSlice():
        _colors = slice;
      case SizesPreviewSlice():
        _sizes = slice;
      case VariantsPreviewSlice():
        _variants = slice;
      case ImagesPreviewSlice():
        _images = slice;
      case BarcodesPreviewSlice():
        _barcodes = slice;
      case StepStatusSlice():
        _stepStatuses = _snapshots.stepStatuses;
      case ReviewPreviewSlice():
        return;
    }
    _hasSnapshot = true;
    _emitPreview();
  }

  void _emitPreview() {
    if (isClosed || !_hasSnapshot) return;
    try {
      final data = ProductPreviewMapper.map(
        identity: _identity,
        colors: _colors,
        sizes: _sizes,
        variants: _variants,
        images: _images,
        barcodes: _barcodes,
        stepStatuses: _stepStatuses,
        status: _productStatus,
        priceAccess: _accessCubit.can(const Permission('pricing.view'))
            ? ProductPreviewPriceAccess.visible
            : ProductPreviewPriceAccess.restricted,
        primaryImagePath: _primaryImagePath,
        fallbackVariantCount: _fallbackVariantCount,
      );
      emit(ProductPreviewState(status: ProductPreviewLoadStatus.ready, data: data));
    } catch (_) {
      emit(const ProductPreviewState(status: ProductPreviewLoadStatus.error));
    }
  }

  void retry() {
    _identity = _snapshots.latest<IdentityPreviewSlice>();
    _colors = _snapshots.latest<ColorsPreviewSlice>();
    _sizes = _snapshots.latest<SizesPreviewSlice>();
    _variants = _snapshots.latest<VariantsPreviewSlice>();
    _images = _snapshots.latest<ImagesPreviewSlice>();
    _barcodes = _snapshots.latest<BarcodesPreviewSlice>();
    _stepStatuses = _snapshots.stepStatuses;
    _hasSnapshot = _identity != null ||
        _colors != null ||
        _sizes != null ||
        _variants != null ||
        _images != null ||
        _barcodes != null ||
        _stepStatuses.isNotEmpty;
    _emitPreview();
  }

  @override
  Future<void> close() async {
    final snapshotSubscription = _snapshotSubscription;
    final accessSubscription = _accessSubscription;
    _snapshotSubscription = null;
    _accessSubscription = null;
    if (snapshotSubscription != null) await snapshotSubscription.cancel();
    if (accessSubscription != null) await accessSubscription.cancel();
    await super.close();
  }
}
