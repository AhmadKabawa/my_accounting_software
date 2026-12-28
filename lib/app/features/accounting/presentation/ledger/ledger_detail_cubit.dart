import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/ledger_failure_keys.dart';
import '../../domain/ledger_models.dart';
import '../../domain/ledger_query.dart';
import '../../domain/ledger_repository.dart';
import 'ledger_access.dart';

sealed class LedgerDetailState<T> {
  const LedgerDetailState();
}
class LedgerLoading<T> extends LedgerDetailState<T> {
  const LedgerLoading();
}
class LedgerFailed<T> extends LedgerDetailState<T> {
  const LedgerFailed(this.failure);
  final Failure failure;
}
class LedgerReady<T> extends LedgerDetailState<T> {
  const LedgerReady(this.data);
  final T data;
}

class JournalDetailCubit extends Cubit<LedgerDetailState<JournalDetail>> {
  JournalDetailCubit(this.repository, this.access, this.id) : super(const LedgerLoading());
  final LedgerRepository repository;
  final AccessCubit access;
  final int id;
  int _version = 0;
  LedgerReadScope? _loadedScope;
  bool _busy = false, _ambiguous = false;
  bool get ambiguous => _ambiguous;
  bool get canPost => access.can(LedgerAccess.post);

  ReversalBlock? block(JournalEntry entry) => reversalBlock(entry,
    canOperateBranch: LedgerAccess.canOperate(access, entry.branchId), ambiguous: _ambiguous);

  LedgerReadScope? get _scope => LedgerAccess.readScope(access.state, LedgerAccess.journalRead);

  Future<void> accessChanged() async {
    if (access.state.status != AccessStatus.loading && _scope != _loadedScope) {
      await load();
    }
  }

  Future<void> load() async {
    final version = ++_version;
    final scope = _scope;
    _loadedScope = scope;
    emit(const LedgerLoading());
    final result = scope != null
        ? await repository.journalDetail(id)
        : const Left<Failure, JournalDetail>(PermissionFailure());
    if (isClosed || version != _version) return;
    if (scope != _scope) {
      _loadedScope = null;
      emit(const LedgerFailed(PermissionFailure()));
      return;
    }
    result.fold((f) => emit(LedgerFailed(f)), (d) => emit(LedgerReady(d)));
  }

  Future<Either<Failure, Unit>> reverse(String reason) async {
    if (!canPost) return const Left(PermissionFailure());
    if (_busy || _ambiguous) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.ambiguous));
    if (reason.trim().isEmpty) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.reasonRequired));
    _busy = true;
    try {
      final fresh = await repository.journalDetail(id);
      final detail = fresh.fold((_) => null, (d) => d);
      if (detail == null) return fresh.fold(Left.new, (_) => const Left(NotFoundFailure()));
      if (!canPost || block(detail.entry) != null) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.invalidState));
      final result = await repository.reverse(id, reason);
      if (result.isLeft() && !result.fold((f) => f is ValidationFailure || f is PermissionFailure, (_) => false)) {
        _ambiguous = true;
      }
      if (!isClosed) await load();
      final current = state;
      if (current is LedgerReady<JournalDetail> && current.data.reversal != null) return const Right(unit);
      return _ambiguous ? const Left(ValidationFailure(messageKey: LedgerFailureKeys.ambiguous)) : result;
    } finally {
      _busy = false;
    }
  }
}

class PeriodDetailData {
  const PeriodDetailData(this.period, this.counts);
  final FiscalPeriod period;
  final PeriodCounts counts;
}

class PeriodDetailCubit extends Cubit<LedgerDetailState<PeriodDetailData>> {
  PeriodDetailCubit(this.repository, this.access, this.id) : super(const LedgerLoading());
  final LedgerRepository repository;
  final AccessCubit access;
  final int id;
  int _version = 0;
  (LedgerReadScope, LedgerReadScope?)? _loadedScope;
  bool _busy = false;
  bool get canChange => LedgerAccess.canChangePeriod(access);

  (LedgerReadScope, LedgerReadScope?)? get _scope {
    final state = access.state;
    final period = LedgerAccess.readScope(state, LedgerAccess.periodRead);
    return period == null ? null : (period, LedgerAccess.readScope(state, LedgerAccess.journalRead));
  }

  Future<void> accessChanged() async {
    if (access.state.status != AccessStatus.loading && _scope != _loadedScope) {
      await load();
    }
  }

  Future<int?> _count(String status) async {
    if (!access.can(LedgerAccess.journalRead)) return null;
    final result = await repository.journals(LedgerQuery(periodId: id, status: status, pageSize: 1));
    return result.fold((_) => null, (page) => page.totalIsExact ? page.totalCount : null);
  }

  Future<void> load() async {
    final version = ++_version;
    final scope = _scope;
    _loadedScope = scope;
    emit(const LedgerLoading());
    if (scope == null) {
      emit(const LedgerFailed(PermissionFailure()));
      return;
    }
    final result = await repository.periodDetail(id);
    if (isClosed || version != _version) return;
    if (scope != _scope) {
      _loadedScope = null;
      emit(const LedgerFailed(PermissionFailure()));
      return;
    }
    final counts = await Future.wait([_count('DRAFT'), _count('POSTED'), _count('REVERSED')]);
    if (isClosed || version != _version) return;
    if (scope != _scope) {
      _loadedScope = null;
      emit(const LedgerFailed(PermissionFailure()));
      return;
    }
    result.fold((f) => emit(LedgerFailed(f)), (p) => emit(LedgerReady(
      PeriodDetailData(p, PeriodCounts(counts[0], counts[1], counts[2])))));
  }

  bool canClose(PeriodDetailData data) => LedgerAccess.completeScope(access) && data.counts.draft != null;

  Future<Either<Failure, FiscalPeriod>> transition(FiscalPeriod period, PeriodStatus target) async {
    if (!canChange) return const Left(PermissionFailure());
    if (_busy || !canTransition(period.status, target)) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.invalidState));
    _busy = true;
    try {
      if (target == PeriodStatus.closed && (!LedgerAccess.completeScope(access) || await _count('DRAFT') == null)) {
        return const Left(ValidationFailure(messageKey: LedgerFailureKeys.scope));
      }
      if (!canChange) return const Left(PermissionFailure());
      final result = await repository.transition(period, target);
      if (!isClosed) await load();
      return result;
    } finally {
      _busy = false;
    }
  }
}
