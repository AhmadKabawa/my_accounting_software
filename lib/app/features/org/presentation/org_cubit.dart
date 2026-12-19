import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';

class OrgListState<T> extends Equatable {
  const OrgListState({
    this.query = const OrgQuery(),
    this.loading = true,
    this.result,
    this.failure,
  });

  final OrgQuery query;
  final bool loading;
  final PaginatedResult<T>? result;
  final Failure? failure;

  @override
  List<Object?> get props => [query, loading, result, failure];
}

class OrgState extends Equatable {
  const OrgState({
    this.branches = const OrgListState<Branch>(),
    this.warehouses = const OrgListState<Warehouse>(),
    this.expanded = false,
    this.warehouseBranchId,
    this.saving = false,
    this.writeFailure,
  });

  final OrgListState<Branch> branches;
  final OrgListState<Warehouse> warehouses;
  final bool expanded;
  final int? warehouseBranchId;
  final bool saving;
  final Failure? writeFailure;

  OrgState copyWith({
    OrgListState<Branch>? branches,
    OrgListState<Warehouse>? warehouses,
    bool? expanded,
    int? warehouseBranchId,
    bool changeScope = false,
    bool? saving,
    Failure? writeFailure,
    bool clearWriteFailure = false,
  }) => OrgState(
    branches: branches ?? this.branches,
    warehouses: warehouses ?? this.warehouses,
    expanded: expanded ?? this.expanded,
    warehouseBranchId: changeScope
        ? warehouseBranchId
        : this.warehouseBranchId,
    saving: saving ?? this.saving,
    writeFailure: clearWriteFailure
        ? null
        : writeFailure ?? this.writeFailure,
  );

  @override
  List<Object?> get props => [
    branches, warehouses, expanded, warehouseBranchId, saving, writeFailure,
  ];
}

class OrgCubit extends Cubit<OrgState> {
  OrgCubit({
    required this.repository,
    required this.canRead,
    required this.canManage,
    required this.canCentral,
    this.fixedBranchId,
  }) : super(const OrgState());

  final OrgRepository repository;
  final bool Function() canRead;
  final bool Function() canManage;
  final bool Function() canCentral;
  final int? fixedBranchId;
  Timer? _branchTimer;
  Timer? _warehouseTimer;
  int _branchSequence = 0;
  int _warehouseSequence = 0;

  Future<void> load() async {
    await loadBranches();
    if (!isClosed && fixedBranchId != null &&
        state.branches.result?.items.isNotEmpty == true) {
      await expand(fixedBranchId);
    }
  }

  Future<void> loadBranches([OrgQuery? query]) async {
    _branchTimer?.cancel();
    final request = ++_branchSequence;
    final next = query ?? state.branches.query;
    emit(state.copyWith(branches: OrgListState(query: next)));
    if (!canRead()) {
      emit(state.copyWith(branches: OrgListState(
        query: next, loading: false, failure: const PermissionFailure(),
      )));
      return;
    }
    final result = await repository.branches(next, branchId: fixedBranchId);
    if (isClosed || request != _branchSequence) return;
    result.fold(
      (failure) => emit(state.copyWith(branches: OrgListState(
        query: next, loading: false, failure: failure,
      ))),
      (rows) => emit(state.copyWith(branches: OrgListState(
        query: next, loading: false, result: rows,
      ))),
    );
  }

  Future<void> expand(int? branchId) async {
    if (branchId == null && !canCentral()) return;
    _warehouseTimer?.cancel();
    _warehouseSequence++;
    emit(state.copyWith(
      expanded: true,
      changeScope: true,
      warehouseBranchId: branchId,
      warehouses: const OrgListState<Warehouse>(),
    ));
    await loadWarehouses();
  }

  void collapse() {
    _warehouseTimer?.cancel();
    _warehouseSequence++;
    emit(state.copyWith(expanded: false));
  }

  Future<void> loadWarehouses([OrgQuery? query]) async {
    if (!state.expanded) return;
    _warehouseTimer?.cancel();
    final request = ++_warehouseSequence;
    final next = query ?? state.warehouses.query;
    final branchId = state.warehouseBranchId;
    emit(state.copyWith(warehouses: OrgListState(query: next)));
    if (!canRead() || (branchId == null && !canCentral())) {
      emit(state.copyWith(warehouses: OrgListState(
        query: next, loading: false, failure: const PermissionFailure(),
      )));
      return;
    }
    final result = await repository.warehouses(next, branchId: branchId);
    if (isClosed || request != _warehouseSequence) return;
    result.fold(
      (failure) => emit(state.copyWith(warehouses: OrgListState(
        query: next, loading: false, failure: failure,
      ))),
      (rows) => emit(state.copyWith(warehouses: OrgListState(
        query: next, loading: false, result: rows,
      ))),
    );
  }

  void searchBranches(String value) {
    _branchTimer?.cancel();
    _branchSequence++;
    final next = state.branches.query.copyWith(search: value, page: 1);
    emit(state.copyWith(branches: OrgListState(query: next)));
    _branchTimer = Timer(
      const Duration(milliseconds: 300),
      () => loadBranches(next),
    );
  }

  void searchWarehouses(String value) {
    _warehouseTimer?.cancel();
    _warehouseSequence++;
    final next = state.warehouses.query.copyWith(search: value, page: 1);
    emit(state.copyWith(warehouses: OrgListState(query: next)));
    _warehouseTimer = Timer(
      const Duration(milliseconds: 300),
      () => loadWarehouses(next),
    );
  }

  Future<T?> _write<T>(
    Future<Either<Failure, T>> Function() request,
  ) async {
    if (state.saving || isClosed) return null;
    if (!canRead() || !canManage()) {
      emit(state.copyWith(writeFailure: const PermissionFailure()));
      return null;
    }
    emit(state.copyWith(saving: true, clearWriteFailure: true));
    final result = await request();
    if (isClosed) return null;
    return result.fold(
      (failure) {
        emit(state.copyWith(saving: false, writeFailure: failure));
        return null;
      },
      (value) {
        emit(state.copyWith(saving: false));
        return value;
      },
    );
  }

  void clearWriteFailure() =>
      emit(state.copyWith(clearWriteFailure: true));

  Future<Branch?> saveBranch(BranchDraft draft, {int? id}) async {
    final saved = await _write(
      () => id == null
          ? repository.createBranch(draft)
          : repository.updateBranch(id, draft),
    );
    if (saved != null && !isClosed) {
      await loadBranches(state.branches.query.copyWith(page: 1));
    }
    return saved;
  }

  Future<Warehouse?> saveWarehouse(WarehouseDraft draft, {int? id}) async {
    if (draft.branchId == null && !canCentral()) {
      emit(state.copyWith(writeFailure: const PermissionFailure()));
      return null;
    }
    final saved = await _write(
      () => id == null
          ? repository.createWarehouse(draft)
          : repository.updateWarehouse(id, draft),
    );
    if (saved != null && !isClosed && state.expanded &&
        state.warehouseBranchId == saved.branchId) {
      await loadWarehouses(state.warehouses.query.copyWith(page: 1));
    }
    return saved;
  }

  Future<void> setBranchActive(Branch branch, bool active) async {
    final saved = await _write(() => repository.branchActive(branch.id, active));
    if (saved != null && !isClosed) await loadBranches();
  }

  Future<void> setWarehouseActive(Warehouse warehouse, bool active) async {
    if (warehouse.branchId == null && !canCentral()) {
      emit(state.copyWith(writeFailure: const PermissionFailure()));
      return;
    }
    final saved = await _write(
      () => repository.warehouseActive(warehouse.id, active),
    );
    if (saved != null && !isClosed) await loadWarehouses();
  }

  /// Failure to count is treated conservatively: show the warning.
  Future<bool> risksDamagedReceipt(Warehouse warehouse) async {
    if (!canRead() || !canManage()) return true;
    final id = warehouse.branchId;
    if (id == null || !warehouse.isActive ||
        warehouse.type != WarehouseType.damaged) {
      return false;
    }
    final result = await repository.activeDamagedCount(id);
    return result.fold((_) => true, (count) => count <= 1);
  }

  @override
  Future<void> close() {
    _branchTimer?.cancel();
    _warehouseTimer?.cancel();
    return super.close();
  }
}
