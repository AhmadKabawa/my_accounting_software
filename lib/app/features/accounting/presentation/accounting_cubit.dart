import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/accounting_failure_keys.dart';
import '../domain/accounting_models.dart';
import '../domain/accounting_repository.dart';
import '../domain/account_tree.dart';

import 'routing/accounting_routes.dart';
import 'package:accounting_software/app/core/access/permissions.dart';

sealed class AccountingState extends Equatable {
  const AccountingState();
  @override
  List<Object?> get props => [];
}

final class AccountingLoading extends AccountingState {
  const AccountingLoading();
}

final class AccountingDenied extends AccountingState {
  const AccountingDenied();
}

final class AccountingFailed extends AccountingState {
  const AccountingFailed(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class AccountingReady extends AccountingState {
  const AccountingReady(
    this.snapshot, {
    this.retryingDisplay = false,
    this.retryingData,
  });
  final AccountingSnapshot snapshot;
  final bool retryingDisplay;
  final AccountingDataRead? retryingData;
  @override
  List<Object?> get props => [snapshot, retryingDisplay, retryingData];
}

class AccountingCubit extends Cubit<AccountingState> {
  AccountingCubit(this.repository, this.access) : super(const AccountingLoading());
  final AccountingRepository repository;
  final AccessCubit access;
  int _version = 0;
  bool _busy = false;
  _AccountingScope? _loadedScope;

  bool get canRead => access.can(AccountingRoutes.read);
  bool get canManage => access.can(Permissions.accounting.manage);
  bool get completeMovementScope =>
      access.state.snapshot?.isSuperAdmin == true;
  bool canOperateBranch(int id) =>
      access.state.snapshot?.viewableBranches.any(
        (branch) => branch.id == id && branch.canOperate,
      ) == true;

  _AccountingScope? get _currentScope {
    final state = access.state;
    final snapshot = state.snapshot;
    if (snapshot == null || !canRead) return null;
    return _AccountingScope(
      snapshot.userId,
      state.selectedBranchId,
      snapshot.isSuperAdmin,
      {
        for (final permission in AccountingRoutes.read.value.split('|'))
          if (access.can(Permission(permission))) permission,
      },
      {for (final branch in snapshot.viewableBranches) (branch.id, branch.canOperate)},
    );
  }

  Future<void> accessChanged() async {
    if (access.state.status == AccessStatus.loading) return;
    if (_currentScope != _loadedScope) {
      await load();
    }
  }

  Future<void> load() async {
    final version = ++_version;
    final scope = _currentScope;
    _loadedScope = scope;
    if (scope == null) {
      emit(const AccountingDenied());
      return;
    }
    emit(const AccountingLoading());
    final result = await repository.load();
    if (isClosed || version != _version) return;
    if (_currentScope != scope) {
      _loadedScope = null;
      emit(const AccountingDenied());
      return;
    }
    emit(result.fold(AccountingFailed.new, AccountingReady.new));
  }

  Future<void> retryDisplay() async {
    final current = state;
    if (current is! AccountingReady) return;
    if (current.snapshot.balancesFailure == null &&
        current.snapshot.currencyFailure == null) return;
    await _retry(current, repository.retryDisplay);
  }

  Future<void> retryAccounts() => _retryData(AccountingDataRead.accounts);
  Future<void> retryMappings() => _retryData(AccountingDataRead.mappings);

  Future<void> _retryData(AccountingDataRead read) async {
    final current = state;
    if (current is! AccountingReady) return;
    final failure = switch (read) {
      AccountingDataRead.accounts => current.snapshot.accountsFailure,
      AccountingDataRead.mappings => current.snapshot.mappingsFailure,
    };
    if (failure == null) return;
    await _retry(current, (snapshot) => repository.retryData(snapshot, read), read: read);
  }

  Future<void> _retry(
    AccountingReady current,
    Future<AccountingSnapshot> Function(AccountingSnapshot) request, {
    AccountingDataRead? read,
  }) async {
    if (isClosed || current.retryingDisplay || current.retryingData != null) return;
    final scope = _currentScope;
    if (scope == null || scope != _loadedScope) {
      await load();
      return;
    }
    final version = _version;
    emit(AccountingReady(
      current.snapshot,
      retryingDisplay: read == null,
      retryingData: read,
    ));
    AccountingSnapshot snapshot;
    try {
      snapshot = await request(current.snapshot);
    } catch (_) {
      snapshot = current.snapshot;
    }
    if (isClosed || version != _version) return;
    if (_currentScope != scope) {
      _loadedScope = null;
      emit(const AccountingDenied());
      return;
    }
    emit(AccountingReady(snapshot));
  }

  Future<Either<Failure, T>> _mutate<T>(
    Future<Either<Failure, T>> Function(AccountingSnapshot) execute,
  ) async {
    final writeAccess = access.state;
    final writeScope = _currentScope;
    bool sameWriteScope() => !isClosed && canManage &&
        identical(access.state, writeAccess) && _currentScope == writeScope;
    if (writeScope == null || !sameWriteScope() || _busy) {
      return const Left(ValidationFailure(messageKey: AccountingFailureKeys.forbidden));
    }
    _busy = true;
    try {
      final current = await repository.load();
      // The validation snapshot belongs to the context that began the write.
      // Do not submit against a new branch/user even if it also grants manage.
      if (!sameWriteScope()) {
        return const Left(ValidationFailure(messageKey: AccountingFailureKeys.forbidden));
      }
      final result = await current.fold(
        (failure) async => Left<Failure, T>(failure),
        execute,
      );
      final refresh = result.fold(
        (failure) => failure.messageKey == AccountingFailureKeys.accountChanged ||
            failure.messageKey == AccountingFailureKeys.mappingChanged,
        (_) => true,
      );
      if (sameWriteScope() && refresh) await load();
      return result;
    } finally {
      _busy = false;
    }
  }

  Future<Either<Failure, GlAccount>> save(
    AccountDraft draft, {
    GlAccount? original,
  }) => _mutate((snapshot) async {
    if (snapshot.accountsFailure case final failure?) return Left(failure);
    final latest = snapshot.account(original?.id);
    if (original != null && latest != original) {
      return const Left(ValidationFailure(messageKey: AccountingFailureKeys.accountChanged));
    }
    final needsMappings = latest != null &&
        ((latest.active && !draft.active) || (latest.postable && !draft.postable));
    if (needsMappings && snapshot.mappingsFailure != null) {
      return Left(snapshot.mappingsFailure!);
    }
    final error = AccountTree(snapshot.accounts).validate(
      draft, latest, snapshot, completeMovementScope: completeMovementScope,
    );
    if (error != null) {
      return Left(ValidationFailure(messageKey: AccountingFailureKeys.values.byName(error.name)));
    }
    return repository.save(draft, original: original);
  });

  Future<Either<Failure, AccountMapping>> upsert(
    AccountMapping mapping, {
    AccountMapping? original,
  }) =>
      _mutate((snapshot) async {
        final failure = snapshot.accountsFailure ?? snapshot.mappingsFailure;
        if (failure != null) return Left(failure);
        if ((mapping.branchId != null && !canOperateBranch(mapping.branchId!)) ||
            !snapshot.postingAccounts.any((row) => row.id == mapping.accountId) ||
            !snapshot.mappingKeys.contains(mapping.key)) {
          return const Left(ValidationFailure(messageKey: AccountingFailureKeys.invalidMapping));
        }
        final latest = snapshot.mappings.where(
          (row) => row.key == mapping.key && row.branchId == mapping.branchId,
        ).firstOrNull;
        if (latest != original) {
          return const Left(ValidationFailure(messageKey: AccountingFailureKeys.mappingChanged));
        }
        return repository.upsert(mapping, original: original);
      });

  Future<Either<Failure, Unit>> deleteOverride(AccountMapping mapping) =>
      _mutate((snapshot) async {
        if (snapshot.mappingsFailure case final failure?) return Left(failure);
        if (mapping.branchId == null || !canOperateBranch(mapping.branchId!)) {
          return const Left(ValidationFailure(messageKey: AccountingFailureKeys.forbidden));
        }
        if (!snapshot.mappings.contains(mapping)) {
          return const Left(ValidationFailure(messageKey: AccountingFailureKeys.mappingChanged));
        }
        return repository.deleteOverride(mapping);
      });
}

final class _AccountingScope extends Equatable {
  const _AccountingScope(this.user, this.branch, this.superAdmin, this.grants, this.branches);

  final String user;
  final int? branch;
  final bool superAdmin;
  final Set<String> grants;
  final Set<(int, bool)> branches;

  @override
  List<Object?> get props => [user, branch, superAdmin, grants, branches];
}
