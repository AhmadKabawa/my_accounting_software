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
    required this.productName,
    this.modelCode,
    this.brandName,
    this.fallbackVariantCount,
    this.primaryImagePath,
  });

  final ProductPreviewSnapshotStore snapshots;
  final ProductStatus productStatus;
  final String productName;
  final String? modelCode;
  final String? brandName;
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
       _fallbackName = params.productName,
       _fallbackModelCode = params.modelCode,
       _fallbackBrandName = params.brandName,
       super(const ProductPreviewState()) {
    _identity = _mergeIdentity(_snapshots.latest<IdentityPreviewSlice>());
    _colors = _snapshots.latest<ColorsPreviewSlice>();
    _sizes = _snapshots.latest<SizesPreviewSlice>();
    _variants = _snapshots.latest<VariantsPreviewSlice>();
    _images = _snapshots.latest<ImagesPreviewSlice>();
    _barcodes = _snapshots.latest<BarcodesPreviewSlice>();
    _stepStatuses = _snapshots.stepStatuses;
    _snapshotSubscription = _snapshots.stream.listen(_onSlice);
    _accessSubscription = _accessCubit.stream.listen((_) => _emitPreview());
    _emitPreview();
  }

  final ProductPreviewSnapshotStore _snapshots;
  final AccessCubit _accessCubit;
  final ProductStatus _productStatus;
  final int? _fallbackVariantCount;
  final String? _primaryImagePath;
  final String _fallbackName;
  final String? _fallbackModelCode;
  final String? _fallbackBrandName;
  StreamSubscription<ProductPreviewSlice>? _snapshotSubscription;
  StreamSubscription<AccessState>? _accessSubscription;

  IdentityPreviewSlice? _identity;
  ColorsPreviewSlice? _colors;
  SizesPreviewSlice? _sizes;
  VariantsPreviewSlice? _variants;
  ImagesPreviewSlice? _images;
  BarcodesPreviewSlice? _barcodes;
  List<StepStatusSlice> _stepStatuses = const [];

  IdentityPreviewSlice _mergeIdentity(IdentityPreviewSlice? slice) {
    final values = Map<String, Object?>.from(slice?.values ?? const {});
    final name = values['name'];
    if (name is! String || name.trim().isEmpty) {
      values['name'] = _fallbackName;
    }
    final modelCode = values['model_code'];
    if (modelCode is! String || modelCode.trim().isEmpty) {
      values['model_code'] = _fallbackModelCode;
    }
    final brandName = values['brand_name'];
    if (brandName is! String || brandName.trim().isEmpty) {
      values['brand_name'] = _fallbackBrandName;
    }
    return IdentityPreviewSlice(values);
  }

  void _onSlice(ProductPreviewSlice slice) {
    if (slice is IdentityPreviewSlice) {
      _identity = _mergeIdentity(slice);
    } else if (slice is ColorsPreviewSlice) {
      _colors = slice;
    } else if (slice is SizesPreviewSlice) {
      _sizes = slice;
    } else if (slice is VariantsPreviewSlice) {
      _variants = slice;
    } else if (slice is ImagesPreviewSlice) {
      _images = slice;
    } else if (slice is BarcodesPreviewSlice) {
      _barcodes = slice;
    } else if (slice is StepStatusSlice) {
      _stepStatuses = _snapshots.stepStatuses;
    } else {
      return;
    }
    _emitPreview();
  }

  void _emitPreview() {
    if (isClosed) return;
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
    _identity = _mergeIdentity(_snapshots.latest<IdentityPreviewSlice>());
    _colors = _snapshots.latest<ColorsPreviewSlice>();
    _sizes = _snapshots.latest<SizesPreviewSlice>();
    _variants = _snapshots.latest<VariantsPreviewSlice>();
    _images = _snapshots.latest<ImagesPreviewSlice>();
    _barcodes = _snapshots.latest<BarcodesPreviewSlice>();
    _stepStatuses = _snapshots.stepStatuses;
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
