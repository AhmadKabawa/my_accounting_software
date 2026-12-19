import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/entities/product_header_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/use_cases/get_product_header_summary_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/runtime/product_details_runtime.dart';

class ProductDetailsStatusSync {
  ProductDetailsStatusSync({
    required ProductDetailsRuntime runtime,
    required this.productId,
    required this.coordinator,
    required this.isMounted,
    required this.onUpdated,
  }) {
    _subscription = runtime.events.stream.listen((event) {
      if (event is StatusChanged) unawaited(refresh());
    });
  }

  final int productId;
  final ProductDraftCoordinatorCubit coordinator;
  final bool Function() isMounted;
  final ValueChanged<ProductHeaderSummary> onUpdated;
  late final StreamSubscription<ProductDetailsEvent> _subscription;

  Future<Either<Failure, ProductHeaderSummary>> loadSummary() async {
    final result = await sl<GetProductHeaderSummaryUseCase>()(productId);
    if (isMounted()) {
      result.fold<void>(
        (_) {},
        (summary) => coordinator.setBaseline(summary.updatedAt),
      );
    }
    return result;
  }

  Future<void> refresh() async {
    final result = await loadSummary();
    if (!isMounted()) return;
    result.fold<void>((_) {}, onUpdated);
  }

  Future<void> close() => _subscription.cancel();
}
