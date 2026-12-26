import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/warehouse_counts_cubit.dart';

abstract class OrgPagedCubit<T>
    extends PagedListCubit<T, OrgQuery, PagedMutationKind> {
  OrgPagedCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const OrgQuery(), flashMessages: messages);

  final OrgRepository repository;
  final OrgAccess access;

  Future<void> setQuery(OrgQuery query) => applyQueryAndLoad(query);

  @override
  AppKey get deletedMessageKey => OrgKeys.error;

  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;

  @override
  Future<Either<Failure, Unit>> deleteItem(T item) async =>
      const Left(PermissionFailure());
}

class BranchesCubit extends OrgPagedCubit<Branch> {
  BranchesCubit(super.repository, super.access, super.messages);

  @override
  Future<Either<Failure, PaginatedResult<Branch>>> fetch(
    OrgQuery query,
  ) async => access.canListBranches
      ? repository.branches(query)
      : const Left(PermissionFailure());

  Future<List<int?>> countByStatus(OrgQuery query) => Future.wait([
    for (final active in [true, false])
      fetch(query.copyWith(active: active, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<Either<Failure, Branch>> save(
    BranchDraft draft, {
    Branch? original,
  }) async {
    if (!access.manage || original != null && !access.canWrite(original.id)) {
      return const Left(PermissionFailure());
    }
    final result = await (original == null
        ? repository.createBranch(draft)
        : repository.updateBranch(original.id, draft));
    if (result.isRight() && !isClosed) {
      unawaited(
        reloadAfterMutation(
          original == null
              ? PagedMutationKind.created
              : PagedMutationKind.updated,
        ),
      );
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(Branch row) async {
    if (!access.canWrite(row.id)) {
      return const Left(PermissionFailure());
    }
    return runMutation(
      () => repository.branchActive(row.id, !row.isActive),
      kind: PagedMutationKind.statusChanged,
      successMessage: OrgKeys.statusSaved,
      rowId: row.id,
    );
  }
}

class WarehouseListCubit extends OrgPagedCubit<Warehouse> {
  WarehouseListCubit.branch(
    OrgRepository repository,
    OrgAccess access,
    FlashMessages messages,
    Branch branch,
  ) : this._(repository, access, messages, branch.id);

  WarehouseListCubit._(
    super.repository,
    super.access,
    super.messages,
    this.branchId,
  ) {
    counts = WarehouseCountsCubit(repository, access, branchId)..load();
  }

  final int? branchId;
  late final WarehouseCountsCubit counts;
  final _pendingConfirmations = <int>{};
  bool get canWrite => access.canWrite(branchId);

  @override
  Future<Either<Failure, PaginatedResult<Warehouse>>> fetch(
    OrgQuery query,
  ) async => access.scope(branchId)
      ? repository.warehouses(query, branchId: branchId)
      : const Left(PermissionFailure());

  @override
  Future<void> refresh() async {
    await Future.wait<void>([super.refresh(), counts.load()]);
  }

  Future<Either<Failure, Warehouse>> save(
    WarehouseDraft draft, {
    Warehouse? original,
  }) async {
    if (!canWrite ||
        draft.branchId != branchId ||
        original != null && original.branchId != branchId) {
      return const Left(PermissionFailure());
    }
    final result = await (original == null
        ? repository.createWarehouse(draft)
        : repository.updateWarehouse(original.id, draft));
    if (result.isRight() && !isClosed) {
      unawaited(
        reloadAfterMutation(
          original == null
              ? PagedMutationKind.created
              : PagedMutationKind.updated,
        ),
      );
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(Warehouse row) async {
    if (!canWrite || row.branchId != branchId) {
      return const Left(PermissionFailure());
    }
    return runMutation(
      () => repository.warehouseActive(row.id, !row.isActive),
      kind: PagedMutationKind.statusChanged,
      successMessage: OrgKeys.statusSaved,
      rowId: row.id,
    );
  }

  Future<bool> risksDamagedReceipt(Warehouse row) async {
    if (!canWrite || row.branchId != branchId) return true;
    if (branchId == null ||
        !row.isActive ||
        row.type != WarehouseType.damaged) {
      return false;
    }
    return (await repository.activeDamagedCount(
      branchId!,
    )).fold((_) => true, (count) => count <= 1);
  }

  Future<void> confirmStatus(
    Warehouse row,
    Future<void> Function(bool risk) confirm,
  ) async {
    if (!canWrite ||
        row.branchId != branchId ||
        !_pendingConfirmations.add(row.id)) {
      return;
    }
    try {
      final risk = row.isActive && await risksDamagedReceipt(row);
      if (!isClosed && canWrite) await confirm(risk);
    } finally {
      _pendingConfirmations.remove(row.id);
    }
  }

  @override
  Future<void> close() async {
    await counts.close();
    await super.close();
  }
}

class CentralWarehousesCubit extends WarehouseListCubit {
  CentralWarehousesCubit(
    OrgRepository repository,
    OrgAccess access,
    FlashMessages messages,
  ) : super._(repository, access, messages, null);
}
