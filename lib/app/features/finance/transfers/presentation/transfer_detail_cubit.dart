import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';

class TransferDetailState extends Equatable {
  const TransferDetailState({this.transfer, this.failure, this.reversal, this.loading = true,
    this.busy = false, this.blocked = false});
  final MoneyTransfer? transfer, reversal;
  final Failure? failure;
  final bool loading, busy, blocked;
  @override
  List<Object?> get props => [transfer, reversal, failure, loading, busy, blocked];
}

class TransferDetailCubit extends Cubit<TransferDetailState> {
  TransferDetailCubit(this.repository, this.access, this.id) : super(const TransferDetailState());
  final TransferRepository repository;
  final AccessCubit access;
  final int id;
  int _request = 0;
  Object? get scope => (access.state.snapshot?.userId, access.state.selectedBranchId);

  bool get canManage {
    final transfer = state.transfer;
    return access.can(TransferAccess.write) &&
      transfer?.status == TransferStatus.draft &&
      TransferAccess.canAccount(access.state.snapshot, transfer?.from.account) &&
      TransferAccess.canAccount(access.state.snapshot, transfer?.to.account);
  }

  bool get canCancel => canPost && state.transfer?.uuid != null && repository is TransferCancellation;

  Future<Either<Failure, int>> cancel(MoneyTransfer confirmed) async {
    if (!canCancel || state.transfer != confirmed) return const Left(PermissionFailure());
    final before = scope;
    emit(TransferDetailState(loading: false, transfer: confirmed, busy: true));
    final result = await (repository as TransferCancellation).cancelDraft(confirmed);
    if (isClosed || before != scope || !access.can(TransferAccess.read)) {
      return const Left(PermissionFailure());
    }
    await load();
    return result;
  }

  bool get canPost => canManage && !state.busy && !state.blocked;

  bool canAccessReversal(MoneyTransfer transfer) {
    final snapshot = access.state.snapshot;
    return !isClosed &&
        access.can(TransferAccess.read) &&
        access.can(Permissions.accounting.post) &&
        TransferAccess.canAccount(snapshot, transfer.from.account) &&
        TransferAccess.canAccount(snapshot, transfer.to.account);
  }

  bool get _eligible {
    final transfer = state.transfer;
    return transfer != null &&
        transfer.status == TransferStatus.posted &&
        transfer.reversalOfId == null &&
        state.reversal == null &&
        canAccessReversal(transfer);
  }

  bool get canReverse => _eligible && !state.busy && !state.blocked;

  Future<Either<Failure, int>> reverse(String reason) async {
    if (!canReverse) return const Left(PermissionFailure());
    if (reason.trim().isEmpty) {
      return const Left(ValidationFailure(messageKey: MoneyTransferKeys.requiredReason));
    }
    final before = scope;
    final request = _request;
    final transfer = state.transfer;
    emit(TransferDetailState(loading: false, transfer: transfer, busy: true));
    bool current() => !isClosed && before == scope && request == _request;
    final result = await repository.reverse(
      id,
      reason.trim(),
      canContinue: () => current() && _eligible,
    );
    if (!current() || !access.can(TransferAccess.read)) {
      return const Left(PermissionFailure());
    }
    final failure = result.fold((error) => error, (_) => null);
    if (failure == null || failure.messageKey == ErpErrorKeys.docBadTransition) {
      await load();
    } else {
      emit(TransferDetailState(
        loading: false,
        transfer: transfer,
        blocked: failure is TransferWritePending,
      ));
    }
    return result;
  }

  Future<void> load() async {
    final request = ++_request;
    final before = scope;
    emit(const TransferDetailState());
    if (!access.can(TransferAccess.read)) {
      emit(const TransferDetailState(loading: false, failure: PermissionFailure()));
      return;
    }
    final result = await repository.detail(id);
    if (isClosed || request != _request || before != scope || !access.can(TransferAccess.read)) return;
    final transfer = result.fold<MoneyTransfer?>((_) => null, (row) => row);
    if (transfer == null) {
      result.fold((failure) => emit(TransferDetailState(loading: false, failure: failure)), (_) {});
      return;
    }
    final reversal = await repository.reversal(id);
    if (isClosed || request != _request || before != scope || !access.can(TransferAccess.read)) return;
    reversal.fold(
      (failure) => emit(TransferDetailState(loading: false, failure: failure)),
      (row) => emit(TransferDetailState(
        loading: false,
        transfer: transfer,
        reversal: row,
      )),
    );
  }

  Future<Either<Failure, TransferPostReceipt>> post() async {
    if (!canPost) return const Left(PermissionFailure());
    final transfer = state.transfer;
    final before = scope;
    emit(TransferDetailState(loading: false, transfer: transfer, busy: true));
    final result = await repository.post(id, canContinue: () => !isClosed && before == scope && canManage);
    if (isClosed || before != scope || !access.can(TransferAccess.read)) {
      return const Left(PermissionFailure());
    }
    if (result.isRight()) {
      await load();
    } else {
      emit(TransferDetailState(loading: false, transfer: transfer,
        blocked: result.fold((failure) => failure is TransferWritePending, (_) => false)));
    }
    return result;
  }
}
