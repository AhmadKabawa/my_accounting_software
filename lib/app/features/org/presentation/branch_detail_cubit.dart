import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';

sealed class BranchDetailState {
  const BranchDetailState();
}

final class BranchDetailLoading extends BranchDetailState {
  const BranchDetailLoading();
}

final class BranchDetailError extends BranchDetailState {
  const BranchDetailError(this.failure);
  final Failure failure;
}

final class BranchDetailReady extends BranchDetailState {
  const BranchDetailReady(this.branch);
  final Branch branch;
}

class BranchDetailCubit extends Cubit<BranchDetailState> {
  BranchDetailCubit(this.repository, this.access, this.id)
    : super(const BranchDetailLoading());

  final OrgRepository repository;
  final OrgAccess access;
  final int id;
  int _request = 0;

  Future<void> load() async {
    final request = ++_request;
    emit(const BranchDetailLoading());
    if (!access.branch(id)) {
      emit(const BranchDetailError(PermissionFailure()));
      return;
    }
    final result = await repository.branches(
      const OrgQuery(pageSize: 1),
      branchId: id,
    );
    if (!isClosed && request == _request && access.branch(id)) {
      emit(
        result.fold(
          BranchDetailError.new,
          (page) => page.items.isEmpty
              ? const BranchDetailError(NotFoundFailure())
              : BranchDetailReady(page.items.single),
        ),
      );
    }
  }

  Future<Either<Failure, Branch>> save(
    Branch original,
    BranchDraft draft,
  ) async {
    if (!access.canWrite(id) || original.id != id) {
      return const Left(PermissionFailure());
    }
    final result = await repository.updateBranch(id, draft);
    if (!isClosed && access.branch(id)) {
      result.fold((_) {}, (branch) {
        _request++;
        emit(BranchDetailReady(branch));
      });
    }
    return result;
  }
}
