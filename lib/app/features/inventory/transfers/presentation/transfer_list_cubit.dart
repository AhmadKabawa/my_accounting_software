import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../data/transfer_repository.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_query.dart';
import 'transfer_keys.dart';

class TransferListCubit
    extends PagedListCubit<StockTransfer, TransferQuery, PagedMutationKind> {
  TransferListCubit(this.repository, this.access, FlashMessages messages, TransferQuery query)
    : super(initialQuery: query, flashMessages: messages);
  final TransferRepository repository;
  final AccessCubit access;
  TransferScope get scope =>
      TransferScope(access.state.isReady ? access.state.snapshot : null);
  CancelToken? _token;

  @override
  Future<Either<Failure, PaginatedResult<StockTransfer>>> fetch(TransferQuery q) async {
    _token?.cancel();
    final token = _token = CancelToken();
    final before = scope;
    final result = await repository.list(q, before, token: token);
    return before.snapshot == scope.snapshot ? result : const Left(PermissionFailure());
  }

  Future<void> setQuery(TransferQuery q) => applyQueryAndLoad(q);

  Future<List<int?>> stats(TransferQuery q) async {
    final s = scope;
    final counts = await Future.wait([
      for (final status in TransferStatus.values.take(4))
        repository.count(q.change(status: status), s).then((r) => r.fold((_) => null, (v) => v)),
    ]);
    return s.snapshot == scope.snapshot ? counts : List.filled(4, null);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(StockTransfer item) =>
      repository.deleteDraft(item, scope);
  @override
  AppKey get deletedMessageKey => TransferKeys.deleted;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
