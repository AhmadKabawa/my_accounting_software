import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';

sealed class DeferredExpenseState extends Equatable {
  const DeferredExpenseState();
}

final class DeferredExpenseLoading extends DeferredExpenseState {
  const DeferredExpenseLoading();
  @override
  List<Object?> get props => [];
}

final class DeferredExpenseReady extends DeferredExpenseState {
  const DeferredExpenseReady(this.batch, {required this.hasPrevious});
  final DeferredExpenseBatch batch;
  final bool hasPrevious;
  @override
  List<Object?> get props => [batch, hasPrevious];
}

final class DeferredExpenseFailure extends DeferredExpenseState {
  const DeferredExpenseFailure(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

class DeferredExpenseEditorCubit extends Cubit<DeferredExpenseState> {
  DeferredExpenseEditorCubit(this.remote, this.branch)
    : super(const DeferredExpenseLoading());
  final DeferredExpenseRemote remote;
  final int branch;
  final List<int?> _pages = [null];
  int _load = 0;
  bool _posting = false;

  Future<void> read() async {
    final load = ++_load;
    emit(const DeferredExpenseLoading());
    final result = await remote.read(branch, before: _pages.last);
    if (isClosed || load != _load) return;
    result.when(
      success: (batch) {
        if (batch.documents.isEmpty && _pages.length > 1) {
          previous();
        } else {
          emit(DeferredExpenseReady(batch, hasPrevious: _pages.length > 1));
        }
      },
      failure: (failure) =>
          emit(DeferredExpenseFailure(ExceptionMapper.map(failure))),
    );
  }

  void next(int last) {
    _pages.add(last);
    read();
  }

  void previous() {
    if (_pages.length <= 1) return;
    _pages.removeLast();
    read();
  }

  Future<AppKey?> submit(Future<ApiResult<int>> Function() action) async {
    if (_posting || isClosed) {
      throw StateError('Posting is already in progress');
    }
    _posting = true;
    try {
      final result = await action();
      return result.when(
        success: (_) => null,
        failure: (failure) => ExceptionMapper.map(failure).messageKey,
      );
    } finally {
      _posting = false;
    }
  }

  void refreshAfterPosting() {
    _pages
      ..clear()
      ..add(null);
    read();
  }
}
