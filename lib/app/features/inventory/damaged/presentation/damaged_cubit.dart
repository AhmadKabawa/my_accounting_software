import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';

import '../../domain/inventory_models.dart';
import '../domain/damaged_stock_repository.dart';
import '../domain/damaged_stock.dart';
import 'damaged_keys.dart';

class DamagedCubit
    extends PagedListCubit<DamagedStock, DamagedQuery, PagedMutationKind> {
  DamagedCubit(
    this.repository,
    this.access,
    FlashMessages messages,
    DamagedQuery query,
  ) : super(initialQuery: query, flashMessages: messages);
  final DamagedStockRepository repository;
  final AccessCubit access;
  InventoryScope get scope =>
      InventoryScope(access.state.isReady ? access.state.snapshot : null);
  (InventoryScope, int?) get _scopeKey => (scope, access.state.selectedBranchId);
  Completer<void>? _cancellation;

  void _cancelRead() {
    final cancellation = _cancellation;
    if (cancellation != null && !cancellation.isCompleted) cancellation.complete();
  }

  @override
  Future<Either<Failure, PaginatedResult<DamagedStock>>> fetch(
    DamagedQuery q,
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

  Future<void> setQuery(DamagedQuery query) => applyQueryAndLoad(query);

  Future<List<int?>> counts(DamagedQuery query) async {
    final before = scope;
    final key = _scopeKey;
    final base = query.change(search: '');
    final total = repository.count(base, before).onError((_, _) => null);
    final matching = query.search.isEmpty
        ? total
        : repository.count(query, before).onError((_, _) => null);
    final counts = await Future.wait([total, matching]);
    return !isClosed && key == _scopeKey ? counts : const [null, null];
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(DamagedStock item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => DamagedKeys.title;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _cancelRead();
    return super.close();
  }
}
