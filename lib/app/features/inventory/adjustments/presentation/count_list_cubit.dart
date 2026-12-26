import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../data/count_repository.dart';
import '../domain/count_query.dart';
import '../domain/stock_adjustment.dart';
import 'count_keys.dart';

class CountListCubit
    extends PagedListCubit<StockAdjustment, CountQuery, PagedMutationKind> {
  CountListCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const CountQuery(), flashMessages: messages);
  final CountRepository repository;
  final AccessCubit access;
  CountScope get scope =>
      CountScope(access.state.isReady ? access.state.snapshot : null);
  CancelToken? _token;
  @override
  Future<Either<Failure, PaginatedResult<StockAdjustment>>> fetch(
    CountQuery q,
  ) async {
    _token?.cancel();
    final token = _token = CancelToken();
    final before = scope;
    final result = await repository.list(q, before, token: token);
    return before.snapshot == scope.snapshot
        ? result
        : const Left(PermissionFailure());
  }

  Future<void> setQuery(CountQuery q) => applyQueryAndLoad(q);
  void setStatus(String status) => setQuery(
    state.query.change(
      status: status == 'ALL' ? null : status,
      clearStatus: status == 'ALL',
    ),
  );
  Future<List<int?>> stats(CountQuery q) async {
    final s = scope;
    final result = await Future.wait([
      for (final status in ['ALL', 'DRAFT', 'POSTED_ORIGINAL', 'REVERSED'])
        repository
            .count(
              q.change(
                status: status == 'ALL' ? null : status,
                clearStatus: status == 'ALL',
              ),
              s,
            )
            .then((r) => r.fold((_) => null, (n) => n)),
    ]);
    return s.snapshot == scope.snapshot ? result : List.filled(4, null);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(StockAdjustment row) =>
      repository.deleteDraft(row, scope);
  @override
  AppKey get deletedMessageKey => CountKeys.deleted;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
