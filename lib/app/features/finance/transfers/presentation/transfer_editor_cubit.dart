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

class TransferEditorState extends Equatable {
  const TransferEditorState({this.saved, this.busy = false, this.blocked = false, this.pendingId});
  final MoneyTransfer? saved;
  final bool busy, blocked;
  final int? pendingId;
  @override
  List<Object?> get props => [saved, busy, blocked, pendingId];
}

class TransferEditorCubit extends Cubit<TransferEditorState> {
  TransferEditorCubit(this.repository, this.access, MoneyTransfer? original)
      : _scope = (access.state.snapshot?.userId, access.state.selectedBranchId),
        super(TransferEditorState(saved: original));
  final TransferRepository repository;
  final AccessCubit access;
  final (String?, int?) _scope;
  bool get allowed => access.can(TransferAccess.write) && !state.blocked &&
    _scope == (access.state.snapshot?.userId, access.state.selectedBranchId);
  bool canAccounts(TransferAccount? from, TransferAccount? to) => allowed &&
      TransferAccess.canAccount(access.state.snapshot, from) &&
      TransferAccess.canAccount(access.state.snapshot, to);

  Future<Either<Failure, MoneyTransfer>> save(TransferDraft draft) async {
    if (state.busy || !canAccounts(draft.fromAccount, draft.toAccount)) {
      return const Left(PermissionFailure());
    }
    if (!draft.isValid) return const Left(ValidationFailure());
    final old = state.saved;
    emit(TransferEditorState(saved: old, busy: true));
    final result = await repository.saveDraft(draft, original: old);
    if (isClosed) return const Left(PermissionFailure());
    final allowedAfter = canAccounts(draft.fromAccount, draft.toAccount);
    result.fold((failure) => emit(TransferEditorState(saved: old, blocked: failure is TransferWritePending,
      pendingId: failure is TransferWritePending ? failure.id : null)),
      (row) => emit(TransferEditorState(saved: row)));
    return allowedAfter ? result : const Left(PermissionFailure());
  }

  Future<Either<Failure, TransferPostReceipt>> post(TransferDraft draft) async {
    if (state.busy || !canAccounts(draft.fromAccount, draft.toAccount)) {
      return const Left(PermissionFailure());
    }
    final saved = await save(draft);
    return saved.fold((failure) async => Left(failure), (row) async {
      if (isClosed || !canAccounts(row.from.account, row.to.account)) {
        return const Left(PermissionFailure());
      }
      emit(TransferEditorState(saved: row, busy: true));
      final result = await repository.post(row.id,
        canContinue: () => !isClosed && canAccounts(row.from.account, row.to.account));
      if (isClosed) return const Left(PermissionFailure());
      final allowedAfter = allowed;
      result.fold((failure) => emit(TransferEditorState(saved: row, blocked: failure is TransferWritePending,
          pendingId: failure is TransferWritePending ? failure.id ?? row.id : null)),
        (_) => emit(TransferEditorState(saved: row, blocked: true)));
      return allowedAfter ? result : const Left(PermissionFailure());
    });
  }
}
