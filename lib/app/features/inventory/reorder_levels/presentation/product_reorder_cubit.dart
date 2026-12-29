import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../domain/product_reorder_repository.dart';
import '../domain/product_reorder_policy.dart';

typedef ProductReorderState = ({
  ProductReorderPolicy? policy,
  Failure? failure,
  ProductReorderReceipt? receipt,
  ProductReorderUpdate? pending,
  bool loading,
  bool saving,
});

class ProductReorderCubit extends Cubit<ProductReorderState> {
  ProductReorderCubit({
    required this.repository,
    required this.productId,
    required this.canOperate,
    required this.createRequestId,
    int? initialWarehouse,
  }) : _warehouse = initialWarehouse,
       super(_state(loading: true));

  final ProductReorderRepository repository;
  final int productId;
  final bool Function(int) canOperate;
  final String Function() createRequestId;
  int? _warehouse;
  bool _writeUnavailable = false;

  bool canEdit(ProductReorderPolicy policy) {
    final warehouse = policy.warehouse;
    return !_writeUnavailable &&
        warehouse != null &&
        warehouse.isWritable &&
        warehouse.revision == policy.revision &&
        canOperate(warehouse.id);
  }

  bool canApplyToAll(ProductReorderPolicy policy) =>
      canEdit(policy) &&
      policy.allTargets.length > 1 &&
      policy.allTargets.every((warehouse) => canOperate(warehouse.id));

  Future<void> open({ProductReorderReceipt? receipt, Failure? notice}) async {
    emit(_state(loading: true, receipt: receipt));
    final result = await repository.load(productId);
    if (isClosed) return;
    await result.fold(
      (error) async => emit(_state(failure: error, receipt: receipt)),
      (policy) async {
        if (policy.warehouses.any((warehouse) => warehouse.id == _warehouse)) {
          await _loadWarehouse(_warehouse!, notice: notice, receipt: receipt);
        } else {
          _warehouse = null;
          emit(_state(policy: policy, failure: notice, receipt: receipt));
        }
      },
    );
  }

  Future<void> selectWarehouse(int id) async {
    if (state.loading ||
        state.saving ||
        state.pending != null ||
        !(state.policy?.warehouses.any((row) => row.id == id) ?? false)) {
      return;
    }
    _warehouse = id;
    await _loadWarehouse(id);
  }

  Future<void> _loadWarehouse(
    int id, {
    Failure? notice,
    ProductReorderReceipt? receipt,
  }) async {
    emit(_state(loading: true, receipt: receipt));
    final result = await repository.load(productId, warehouseId: id);
    if (isClosed) return;
    emit(
      result.fold(
        (error) => _state(failure: error, receipt: receipt),
        (policy) => _state(policy: policy, failure: notice, receipt: receipt),
      ),
    );
  }

  Future<void> save({
    required bool applyToAll,
    required PolicyLevels? levels,
    int? variantId,
  }) async {
    final policy = state.policy;
    if (state.saving ||
        state.pending != null ||
        policy == null ||
        !canEdit(policy)) {
      return;
    }
    if (applyToAll && (variantId != null || !canApplyToAll(policy))) return;
    if (variantId == null && levels != null && policy.mixedUnits) return;
    if (variantId != null) {
      final variant = policy.variants
          .where((row) => row.id == variantId)
          .firstOrNull;
      if (variant == null ||
          variant.source == PolicySource.unknown ||
          (levels == null && variant.source != PolicySource.override)) {
        return;
      }
    }
    await _submit(
      policy,
      ProductReorderUpdate(
        requestId: createRequestId(),
        productId: productId,
        warehouses: applyToAll ? policy.allTargets : [policy.warehouse!],
        applyToAll: applyToAll,
        unitId: policy.unitId,
        variantId: variantId,
        levels: levels,
      ),
    );
  }

  bool get canRetry {
    final request = state.pending;
    final policy = state.policy;
    return request != null &&
        policy != null &&
        canEdit(policy) &&
        request.warehouses.every((warehouse) => canOperate(warehouse.id));
  }

  Future<void> retry() async {
    if (state.saving || !canRetry) return;
    await _submit(state.policy!, state.pending!);
  }

  Future<void> _submit(
    ProductReorderPolicy policy,
    ProductReorderUpdate request,
  ) async {
    emit(_state(policy: policy, pending: request, saving: true));
    final result = await repository.save(request);
    if (isClosed) return;
    await result.fold((error) async {
      if (error is NetworkFailure ||
          error is ServerFailure ||
          error is UnexpectedFailure) {
        emit(_state(policy: policy, pending: request, failure: error));
        return;
      }
      if (error is NotFoundFailure) _writeUnavailable = true;
      await open(notice: error);
    }, (receipt) => open(receipt: receipt));
  }

  static ProductReorderState _state({
    ProductReorderPolicy? policy,
    Failure? failure,
    ProductReorderReceipt? receipt,
    ProductReorderUpdate? pending,
    bool loading = false,
    bool saving = false,
  }) => (
    policy: policy,
    failure: failure,
    receipt: receipt,
    pending: pending,
    loading: loading,
    saving: saving,
  );
}
