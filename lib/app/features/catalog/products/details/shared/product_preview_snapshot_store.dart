import 'dart:async';

import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Page-scoped replay cache for preview slices consumed by lazily opened blocks.
///
/// The P1 ProductPreviewHub remains a broadcast-only contract. The page runtime
/// owns this adapter before any block is opened, so later blocks can read the
/// most recently published immutable snapshot without importing sibling owners.
class ProductPreviewSnapshotStore {
  ProductPreviewSnapshotStore(ProductPreviewHub hub) {
    _subscription = hub.stream.listen(
      (slice) {
        _latestSlices[slice.runtimeType] = slice;
        if (slice is StepStatusSlice) {
          _stepStatuses['${slice.source ?? 'step'}:${slice.step}'] = slice;
        }
        if (!_controller.isClosed) _controller.add(slice);
      },
      onDone: () {
        _subscription = null;
        unawaited(close());
      },
    );
  }

  final StreamController<ProductPreviewSlice> _controller =
      StreamController<ProductPreviewSlice>.broadcast();
  final Map<Type, ProductPreviewSlice> _latestSlices = {};
  final Map<String, StepStatusSlice> _stepStatuses = {};
  StreamSubscription<ProductPreviewSlice>? _subscription;
  Future<void>? _closeFuture;

  Stream<ProductPreviewSlice> get stream => _controller.stream;

  T? latest<T extends ProductPreviewSlice>() => _latestSlices[T] as T?;

  /// All latest step statuses, keyed by source or step, not just the last event.
  List<StepStatusSlice> get stepStatuses =>
      List.unmodifiable(_stepStatuses.values);

  Future<void> close() {
    final existing = _closeFuture;
    if (existing != null) return existing;
    final closing = _close();
    _closeFuture = closing;
    return closing;
  }

  Future<void> _close() async {
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) await subscription.cancel();
    await _controller.close();
  }
}
