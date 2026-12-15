import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import '../../domain/variants_repository.dart';
import 'variants_section_cubit.dart';

/// The sole constructor/registration point for the variants section Cubit.
/// Toolbar and content obtain the same scope-owned instance through this.
VariantsSectionCubit ensureVariantsSection(
  BuildContext context,
  ProductDetailsScope scope,
) {
  final productId = scope.productId;
  if (productId == null) {
    throw StateError('A saved product ID is required for variants.');
  }
  return scope.ensure(ProductSectionKey.variants, () {
        final cubit = VariantsSectionCubit(
          productId: productId,
          repository: sl<VariantsRepository>(),
          scope: scope,
          previewSnapshots: context.read<ProductPreviewSnapshotStore>(),
          storage: sl.isRegistered<StorageService>()
              ? sl<StorageService>()
              : null,
        );
        unawaited(cubit.load());
        return cubit;
      })
      as VariantsSectionCubit;
}
