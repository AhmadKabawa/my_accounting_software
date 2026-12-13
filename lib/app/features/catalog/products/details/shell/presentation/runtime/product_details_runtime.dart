import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';

class ProductDetailsRuntime {
  ProductDetailsRuntime({
    required int productId,
    required AccessCubit accessCubit,
    required SaveProductDefinitionUseCase saveProductDefinition,
    required Future<void> Function(List<String>) cleanupStoragePaths,
  }) : registry = ProductDraftRegistry(),
       events = ProductDetailsEvents(),
       previewHub = ProductPreviewHub() {
    scope = ProductDetailsScope.fromAccess(
      productId: productId,
      accessCubit: accessCubit,
      registry: registry,
      previewHub: previewHub,
      events: events,
    );
    scope.createBarcodeManager = sl.isRegistered<ProductBarcodesRepository>()
        ? () => ProductBarcodesSection(
            productId: productId,
            repository: sl<ProductBarcodesRepository>(),
            previewHub: previewHub,
          )
        : null;
    coordinator = ProductDraftCoordinatorCubit(
      productId: productId,
      saveProductDefinition: saveProductDefinition,
      registry: registry,
      events: events,
      cleanupStoragePaths: cleanupStoragePaths,
    );
    registry.onChanged = coordinator.refreshDirtyCount;
    previewSnapshots = ProductPreviewSnapshotStore(previewHub);
    scope.latestPreview = previewSnapshots.latest;
  }

  final ProductDraftRegistry registry;
  final ProductDetailsEvents events;
  final ProductPreviewHub previewHub;
  late final ProductPreviewSnapshotStore previewSnapshots;
  late final ProductDetailsScope scope;
  late final ProductDraftCoordinatorCubit coordinator;

  Future<void> close() async {
    await coordinator.close();
    registry.dispose();
    await events.close();
    await previewSnapshots.close();
    await previewHub.close();
  }
}
