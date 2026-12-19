import 'dart:async';

import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

import 'product_details_runtime.dart';

/// Keeps the global save bar synchronized with section-owned draft changes.
class ProductDetailsDirtyTracker {
  ProductDetailsDirtyTracker({
    required ProductDetailsRuntime runtime,
    required ProductDraftCoordinatorCubit coordinator,
  }) : _coordinator = coordinator {
    _previewSubscription = runtime.previewHub.stream.listen(_refresh);
    _eventsSubscription = runtime.events.stream.listen(_refresh);
  }

  final ProductDraftCoordinatorCubit _coordinator;
  late final StreamSubscription<ProductPreviewSlice> _previewSubscription;
  late final StreamSubscription<ProductDetailsEvent> _eventsSubscription;

  void _refresh(Object _) => _coordinator.refreshDirtyCount();

  Future<void> close() async {
    await _previewSubscription.cancel();
    await _eventsSubscription.cancel();
  }
}
