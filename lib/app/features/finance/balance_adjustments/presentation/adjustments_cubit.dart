import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../domain/adjustment_access.dart';
import '../domain/adjustment_query.dart';
import '../domain/balance_adjustment.dart';
import '../data/adjustment_repository.dart';
import '../data/adjustment_lookups.dart';
import 'adjustment_keys.dart';

class AdjustmentsCubit
    extends
        PagedListCubit<BalanceAdjustment, AdjustmentQuery, PagedMutationKind> {
  AdjustmentsCubit(
    this.repository,
    this.lookups,
    this.access,
    FlashMessages messages,
  ) : super(initialQuery: const AdjustmentQuery(), flashMessages: messages);
  final AdjustmentRepository repository;
  final AdjustmentLookups lookups;
  final AccessCubit access;
  CancelToken? _token;

  bool get canRead => access.can(AdjustmentAccess.read);
  bool get canWrite => access.can(AdjustmentAccess.manage);
  @override
  Future<Either<Failure, PaginatedResult<BalanceAdjustment>>> fetch(
    AdjustmentQuery query,
  ) async {
    if (!canRead) return const Left(PermissionFailure());
    _token?.cancel();
    final token = _token = CancelToken();
    final scope = access.state.snapshot;
    final result = await repository.list(query, cancelToken: token);
    return !canRead || scope != access.state.snapshot
        ? const Left(PermissionFailure())
        : result;
  }

  Future<List<int?>> countRows(AdjustmentQuery query) async {
    final scope = access.state.snapshot;
    final entries = await Future.wait([
      for (final status in ['ALL', 'DRAFT', 'POSTED', 'REVERSED'])
        repository
            .count(
              query.copyWith(
                status: status == 'ALL' ? null : status,
                clearStatus: status == 'ALL',
              ),
            )
            .then((r) => MapEntry(status, r.fold((_) => null, (n) => n))),
    ]);
    return canRead && scope == access.state.snapshot
        ? entries.map((e) => e.value).toList()
        : List<int?>.filled(4, null);
  }

  Future<void> setQuery(AdjustmentQuery query) => applyQueryAndLoad(query);
  void setStatus(String status) => setQuery(
    state.query.copyWith(
      page: 1,
      status: status == 'ALL' ? null : status,
      clearStatus: status == 'ALL',
    ),
  );
  @override
  Future<Either<Failure, Unit>> deleteItem(BalanceAdjustment row) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => AdjustmentKeys.title;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
