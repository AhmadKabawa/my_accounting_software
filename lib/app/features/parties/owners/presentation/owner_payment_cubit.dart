import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';

class OwnerPaymentState extends Equatable {
  const OwnerPaymentState({this.busy = false, this.blocked = false, this.pendingId});
  final bool busy, blocked;
  final int? pendingId;
  @override
  List<Object?> get props => [busy, blocked, pendingId];
}

class OwnerPaymentCubit extends Cubit<OwnerPaymentState> {
  OwnerPaymentCubit(this.repository, this.access, this.owner)
      : _scope = (access.state.snapshot?.userId, access.state.selectedBranchId),
        super(const OwnerPaymentState());
  final OwnerPaymentRepository repository;
  final AccessCubit access;
  final Owner owner;
  final (String?, int?) _scope;

  static bool canStart(AccessCubit access, Owner owner) =>
    owner.draft.active && owner.party?.active == true &&
    access.canAll([Permissions.finance.payments, Permissions.owner.transactions]) &&
    access.state.snapshot?.viewableBranches.any((branch) => branch.canOperate) == true;

  bool canSubmit(int? branchId) => !state.blocked && canStart(access, owner) &&
    _scope == (access.state.snapshot?.userId, access.state.selectedBranchId) &&
    access.state.snapshot?.viewableBranches.any((branch) => branch.canOperate && branch.id == branchId) == true;

  Future<Either<Failure, int>> submit(OwnerPaymentDraft draft) async {
    if (state.busy || !canSubmit(draft.branchId) || draft.ownerId != owner.id ||
        draft.partyId != owner.draft.partyId) return const Left(PermissionFailure());
    if (!draft.isValid) return const Left(ValidationFailure());
    emit(const OwnerPaymentState(busy: true));
    final result = await repository.createAndPost(draft, canContinue: () => !isClosed && canSubmit(draft.branchId));
    if (isClosed) return const Left(PermissionFailure());
    final authorized = canSubmit(draft.branchId);
    result.fold((failure) => emit(OwnerPaymentState(blocked: failure is OwnerPaymentPending,
      pendingId: failure is OwnerPaymentPending ? failure.id : null)),
      (_) => emit(const OwnerPaymentState(blocked: true)));
    return authorized ? result : const Left(PermissionFailure());
  }
}
