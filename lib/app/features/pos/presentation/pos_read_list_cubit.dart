import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import '../domain/pos_list_query.dart';

import '../domain/pos_shift_read_repository.dart';

export '../domain/pos_shift_read_repository.dart' show PosReadPage;

final class PosReadListCubit<T> extends PagedListCubit<T, PosListQuery, Unit> {
  PosReadListCubit({
    required PosListQuery query,
    required FlashMessages messages,
    required this.loadPage,
  }) : super(initialQuery: query, flashMessages: messages);

  final Future<PosReadPage<T>> Function(PosListQuery query) loadPage;

  Future<void> apply(PosListQuery query) => applyQueryAndLoad(query);

  @override
  Future<Either<Failure, PaginatedResult<T>>> fetch(PosListQuery query) async {
    try {
      return Right((await loadPage(query)).page);
    } on Failure catch (failure) {
      return Left(failure);
    } on FormatException {
      return const Left(ServerFailure());
    }
  }

  Future<List<int?>> counts(PosListQuery query) async {
    try {
      return (await loadPage(query.copyWith(pageSize: 1))).counts;
    } on Object {
      return const [null, null];
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(T item) async =>
      const Left(PermissionFailure());

  @override
  AppKey get deletedMessageKey => ErrorKeys.permission;

  @override
  Unit buildMutationEffect(PagedMutationKind kind) => unit;
}

CrudSortConfig<PosListQuery, PosReadListCubit<T>> posListSort<T>(
  List<FilterBarSortOption> options,
  PosListSort defaultSort,
) => CrudSortConfig(
  options: options,
  current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
  tableKey: (query) => query.sort.name,
  tableAscending: (query) => query.ascending,
  apply: (cubit, values) {
    final sort = values.firstOrNull;
    cubit.apply(
      cubit.state.query.copyWith(
        sort: sort == null ? defaultSort : PosListSort.values.byName(sort.key),
        ascending: sort?.ascending ?? false,
      ),
    );
  },
  applyTable: (cubit, sort) => cubit.apply(
    cubit.state.query.copyWith(
      sort: PosListSort.values.byName(sort.key),
      ascending: sort.ascending,
    ),
  ),
);
