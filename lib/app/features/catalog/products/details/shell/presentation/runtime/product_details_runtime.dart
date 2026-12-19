import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_details_barcode_manager_factory.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';

class ProductDetailsRuntime {
  ProductDetailsRuntime({
    required int productId,
    required AccessCubit accessCubit,
    required SaveProductDefinitionUseCase saveProductDefinition,
    required Future<void> Function(List<String>) cleanupStoragePaths,
  }) : registry = ProductDraftRegistry(),
       events = ProductDetailsEvents(),
       previewHub = ProductPreviewHub(),
       salesUnitsViewController = SalesUnitsViewController() {
    scope = ProductDetailsScope.fromAccess(
      productId: productId,
      accessCubit: accessCubit,
      registry: registry,
      previewHub: previewHub,
      events: events,
      salesUnitsViewController: salesUnitsViewController,
    );
    scope.createBarcodeManager = () => createProductDetailsBarcodeManager(
      productId: productId,
      previewHub: previewHub,
    );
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
  final SalesUnitsViewController salesUnitsViewController;
  late final ProductPreviewSnapshotStore previewSnapshots;
  late final ProductDetailsScope scope;
  late final ProductDraftCoordinatorCubit coordinator;

  Future<void> close() async {
    scope.dispose();
    await coordinator.close();
    registry.dispose();
    await events.close();
    await previewSnapshots.close();
    await previewHub.close();
  }
}
