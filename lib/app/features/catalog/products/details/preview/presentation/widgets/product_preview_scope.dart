import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/mapper/product_preview_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';

/// Provides the page-scoped preview binder and the shared snapshot contracts.
class ProductPreviewScope extends StatelessWidget {
  const ProductPreviewScope({
    super.key,
    required this.summary,
    required this.snapshots,
    required this.hub,
    required this.child,
  });

  final ProductHeaderSummary summary;
  final ProductPreviewSnapshotStore snapshots;
  final ProductPreviewHub hub;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider<ProductPreviewCubit>(
    key: key,
    create: (_) => sl<ProductPreviewCubit>(
      param1: ProductPreviewCubitParams(
        snapshots: snapshots,
        productStatus: ProductPreviewMapper.parseStatus(summary.status),
        fallbackVariantCount: summary.variantCount,
        primaryImagePath: summary.primaryImagePath,
        primaryImageIsPrimary: summary.primaryImageIsPrimary,
        productName: summary.name,
        modelCode: summary.modelCode,
        brandName: summary.brandName,
      ),
    ),
    child: RepositoryProvider<ProductPreviewSnapshotStore>.value(
      value: snapshots,
      child: RepositoryProvider<ProductPreviewHub>.value(
        value: hub,
        child: child,
      ),
    ),
  );
}
