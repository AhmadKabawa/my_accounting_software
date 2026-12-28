import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/org_pos_models.dart';
import '../domain/org_pos_repository.dart';
import 'org_pos_list_cubit.dart';

class OrgPosFormState extends Equatable {
  const OrgPosFormState(
    this.draft, {
    this.step = 0,
    this.saving = false,
    this.failure,
  });

  final OrgPosDraft draft;
  final int step;
  final bool saving;
  final Failure? failure;

  @override
  List<Object?> get props => [draft, step, saving, failure];
}

class OrgPosFormCubit extends Cubit<OrgPosFormState> {
  OrgPosFormCubit(this.repository, this.access, this.branch, {this.original})
    : initial = original == null
          ? const OrgPosDraft()
          : OrgPosDraft.fromTerminal(original),
      super(
        OrgPosFormState(
          original == null
              ? const OrgPosDraft()
              : OrgPosDraft.fromTerminal(original),
        ),
      );

  final OrgPosRepository repository;
  final AccessCubit access;
  final int branch;
  final OrgPosTerminal? original;
  final OrgPosDraft initial;
  String? _request;

  bool get dirty => state.draft != initial;
  bool get canManage => canConfigurePos(access, branch);
  bool get configurationLocked => original?.hasOpenShift == true;

  void change(OrgPosDraft value) {
    if (state.saving || !canManage || value == state.draft) return;
    _request = null;
    emit(OrgPosFormState(value, step: state.step));
  }

  void stepTo(int value) {
    if (!state.saving) emit(OrgPosFormState(state.draft, step: value));
  }

  bool get canAdvance => switch (state.step) {
    0 => state.draft.cashbox != null,
    1 => state.draft.validIdentity && state.draft.warehouse != null,
    _ => state.draft.canSave,
  };

  Future<Either<Failure, int>> submit() async {
    if (!canManage || state.saving) return const Left(PermissionFailure());
    if (original == null && !state.draft.canSave ||
        original != null && !state.draft.validIdentity) {
      return const Left(ValidationFailure());
    }
    final current = state;
    emit(OrgPosFormState(current.draft, step: current.step, saving: true));
    final result = await repository.save(
      branch,
      current.draft,
      terminal: original?.id,
      request: original == null
          ? (_request ??= repository.newCreationRequest())
          : null,
    );
    if (!isClosed) {
      emit(
        OrgPosFormState(
          current.draft,
          step: current.step,
          failure: result.fold((failure) => failure, (_) => null),
        ),
      );
    }
    return result;
  }
}
