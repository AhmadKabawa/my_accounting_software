import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_failure.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';

class OwnerEditorState extends Equatable {
  const OwnerEditorState({this.busy = false, this.blocked = false});
  final bool busy, blocked;
  @override
  List<Object?> get props => [busy, blocked];
}

class OwnerEditorCubit extends Cubit<OwnerEditorState> {
  OwnerEditorCubit(this.repository, this.access, this.original)
      : _userId = access.state.snapshot?.userId, super(const OwnerEditorState());
  final OwnerRepository repository;
  final AccessCubit access;
  final Owner? original;
  final String? _userId;

  bool get allowed => !state.blocked && _userId == access.state.snapshot?.userId &&
    OwnerAccess.canWrite(access) && (original != null || access.can(Permissions.parties.view));

  Future<Either<Failure, Owner>> save(OwnerDraft draft) async {
    if (!allowed || state.busy) return const Left(PermissionFailure());
    if (!draft.isValid || original != null && original!.draft.partyId != draft.partyId) {
      return const Left(ValidationFailure());
    }
    emit(const OwnerEditorState(busy: true));
    bool canContinue() => !isClosed && allowed;
    final result = original == null
      ? await repository.create(draft, canContinue: canContinue)
      : await repository.update(original!, draft, canContinue: canContinue);
    if (isClosed) return const Left(PermissionFailure());
    final authorized = allowed;
    result.fold((failure) => emit(OwnerEditorState(blocked: failure is OwnerWritePending)),
      (_) => emit(const OwnerEditorState(blocked: true)));
    return authorized ? result : const Left(PermissionFailure());
  }
}
