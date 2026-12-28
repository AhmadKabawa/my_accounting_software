import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';

import '../domain/purchase_return_repository.dart';
import '../domain/purchase_return.dart';
import '../domain/return_access.dart';
import '../domain/return_query.dart';
import 'localization/return_keys.dart';

class ReturnListCubit
    extends PagedListCubit<PurchaseReturn, ReturnQuery, PagedMutationKind> {
  ReturnListCubit(
    this.repository,
    this.access,
    FlashMessages messages,
    ReturnQuery query,
  ) : super(initialQuery: query, flashMessages: messages);

  final PurchaseReturnRepository repository;
  final AccessCubit access;
  ReturnAccess get scope =>
      ReturnAccess(access.state.isReady ? access.state.snapshot : null);
  ReturnScopeKey? get _scopeKey => scope.scopeKey(access.state.selectedBranchId);
  Completer<void>? _cancellation;

  void _cancelRead() {
    final cancellation = _cancellation;
    if (cancellation != null && !cancellation.isCompleted) cancellation.complete();
  }

  @override
  Future<Either<Failure, PaginatedResult<PurchaseReturn>>> fetch(
    ReturnQuery q,
  ) async {
    _cancelRead();
    final cancellation = _cancellation = Completer<void>();
    final before = scope;
    final key = _scopeKey;
    try {
      final data = await repository.list(
        q,
        before,
        cancelled: cancellation.future,
      );
      return !isClosed && key == _scopeKey
          ? Right(data)
          : const Left(PermissionFailure());
    } on Failure catch (failure) {
      return Left(failure);
    } catch (_) {
      return const Left(UnexpectedFailure());
    }
  }

  Future<void> setQuery(ReturnQuery q) => applyQueryAndLoad(q);

  Future<List<int?>> counts(ReturnQuery query) async {
    final before = scope;
    final key = _scopeKey;
    final result = await Future.wait([
      for (final status in [null, ReturnStatus.draft, ReturnStatus.posted])
        repository
            .count(query.change(status: (status,)), before)
            .onError((_, _) => null),
    ]);
    return !isClosed && key == _scopeKey
        ? result
        : const [null, null, null];
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(PurchaseReturn item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => ReturnKeys.title;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _cancelRead();
    return super.close();
  }
}
