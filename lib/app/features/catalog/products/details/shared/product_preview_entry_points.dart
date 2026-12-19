import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';

typedef ProductPreviewColumnBuilder =
    Widget Function({required bool isDesktop});

typedef ProductPreviewScopeBuilder =
    Widget Function({
      Key? key,
      required String productName,
      required String productStatusValue,
      String? modelCode,
      String? brandName,
      int? fallbackVariantCount,
      String? primaryImagePath,
      required bool primaryImageIsPrimary,
      required ProductPreviewSnapshotStore snapshots,
      required ProductPreviewHub hub,
      required Widget child,
    });
