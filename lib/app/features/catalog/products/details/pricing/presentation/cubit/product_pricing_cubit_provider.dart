import 'dart:async';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Owns one pricing Cubit for the lifetime of a ProductDetailsScope.
///
/// Both the price and quantity tabs must obtain this same instance and provide
/// it with BlocProvider.value. The ProductDetailsRuntime closes its events
/// stream during teardown; that onDone signal closes the Cubit exactly once.
abstract final class ProductPricingCubitProvider {
  static final Expando<_ProductPricingCubitOwner> _owners =
      Expando<_ProductPricingCubitOwner>('productPricingCubitOwner');

  static ProductPricingCubit obtain(ProductDetailsScope scope) {
    final existing = _owners[scope];
    if (existing != null) return existing.cubit;

    final productId = scope.productId;
    if (productId == null) {
      throw StateError('A saved product is required for ProductPricingCubit.');
    }

    final cubit = sl<ProductPricingCubit>(param1: productId);
    final owner = _ProductPricingCubitOwner(cubit);
    _owners[scope] = owner;

    final events = scope.events;
    if (events != null) {
      owner.subscription = events.stream.listen(
        (event) {
          if (event is SaveCompleted) unawaited(cubit.load());
        },
        onDone: () => _release(scope, owner),
      );
    } else {
      final previewHub = scope.previewHub;
      if (previewHub != null) {
        owner.subscription = previewHub.stream.listen(
          (_) {},
          onDone: () => _release(scope, owner),
        );
      }
    }

    unawaited(cubit.load());
    return cubit;
  }

  static void _release(
    ProductDetailsScope scope,
    _ProductPricingCubitOwner owner,
  ) {
    if (identical(_owners[scope], owner)) {
      _owners[scope] = null;
    }
    unawaited(owner.close());
  }
}

class _ProductPricingCubitOwner {
  _ProductPricingCubitOwner(this.cubit);

  final ProductPricingCubit cubit;
  StreamSubscription<dynamic>? subscription;
  bool _closed = false;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await subscription?.cancel();
    await cubit.close();
  }
}
