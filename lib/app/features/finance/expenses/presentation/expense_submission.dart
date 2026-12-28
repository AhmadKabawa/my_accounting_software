import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/expense_shift_context.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'expense_shift_messages.dart';

class ExpenseSubmissionState extends Equatable {
  const ExpenseSubmissionState({
    this.id,
    this.busy = false,
    this.posted = false,
    this.failure,
    this.completed = false,
  });
  final int? id;
  final bool busy, posted, completed;
  final AppKey? failure;
  @override
  List<Object?> get props => [id, busy, posted, failure, completed];
}

/// Retains the persisted draft ID before invoking the posting RPC. A response
/// lost during posting is reconciled by reading that exact row on retry.
class ExpenseSubmission extends Cubit<ExpenseSubmissionState> {
  ExpenseSubmission(
    this.repository,
    this.access,
    this.branch, {
    int? originalId,
    this.shift,
  }) : super(ExpenseSubmissionState(id: originalId));
  final ExpensesRepository repository;
  final AccessCubit access;
  final int branch;
  final ExpenseShiftContext? shift;

  Future<bool> submit(
    ExpenseDraft draft, {
    required bool post,
    String? receipt,
  }) async {
    if (state.busy ||
        state.completed ||
        !ExpenseAccess.canWrite(access, branch) ||
        draft.branchId != branch ||
        (shift != null && (!post || !shift!.matches(draft))))
      return false;
    var id = state.id;
    var posted = state.posted;
    if (!post && receipt != null) {
      emit(
        ExpenseSubmissionState(id: id, failure: ExpenseKeys.attachAfterPost),
      );
      return false;
    }
    emit(ExpenseSubmissionState(id: id, posted: posted, busy: true));
    bool failed(AppKey key) {
      if (!isClosed)
        emit(ExpenseSubmissionState(id: id, posted: posted, failure: key));
      return false;
    }

    bool getPermission() => !isClosed && ExpenseAccess.canWrite(access, branch);
    if (id != null && !posted) {
      final current = await repository.detail(branch, id);
      final error = current.fold((failure) => failure, (_) => null);
      if (error != null) return failed(error.messageKey);
      posted = current.fold((_) => false, (row) => row.posted);
      if (posted && shift != null) {
        final result = await repository.postForShift(shift!.session, id);
        final error = result.fold((failure) => failure, (_) => null);
        if (error != null) {
          posted = false;
          return failed(localizeExpenseShiftFailure(error).messageKey);
        }
      }
      if (!posted && !current.fold((_) => false, (row) => row.draft)) {
        return failed(ExpenseKeys.reversed);
      }
    }
    if (!posted) {
      if (!getPermission()) return failed(const PermissionFailure().messageKey);
      final saved = await repository.saveDraft(draft, id: id);
      final error = saved.fold((failure) => failure, (_) => null);
      if (error != null) return failed(error.messageKey);
      id = saved.fold((_) => null, (value) => value)!;
      if (post) {
        if (!getPermission()) return failed(ExpenseKeys.draftRetained);
        final result = await (shift == null
            ? repository.post(id)
            : repository.postForShift(shift!.session, id));
        final error = result.fold((failure) => failure, (_) => null);
        if (error != null)
          return failed(
            shift == null
                ? ExpenseKeys.draftRetained
                : localizeExpenseShiftFailure(error).messageKey,
          );
        posted = true;
      }
    }
    if (posted && receipt != null) {
      if (!getPermission()) return failed(ExpenseKeys.postedAttachFailed);
      if ((await repository.attach(id!, receipt)).isLeft())
        return failed(ExpenseKeys.postedAttachFailed);
    }
    if (!isClosed)
      emit(ExpenseSubmissionState(id: id, posted: posted, completed: true));
    return true;
  }
}
