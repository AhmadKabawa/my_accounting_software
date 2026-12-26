import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';

import '../data/deferred_expense_remote.dart';
import '../domain/deferred_expense.dart';
import '../domain/deferred_expense_query.dart';

class DeferredExpenseListCubit
    extends
        PagedListCubit<
          DeferredExpense,
          DeferredExpenseQuery,
          PagedMutationKind
        > {
  DeferredExpenseListCubit(this.remote, this.branch, FlashMessages messages)
    : super(
        initialQuery: const DeferredExpenseQuery(
          sort: DeferredExpenseSort.date,
        ),
        flashMessages: messages,
      );

  final DeferredExpenseRemote remote;
  final int branch;
  DeferredExpenseBatch? batch;

  @override
  Future<Either<Failure, PaginatedResult<DeferredExpense>>> fetch(
    DeferredExpenseQuery query,
  ) async {
    try {
      final page = await remote.page(branch, query);
      if (!isClosed && state.query == query) batch = page.batch;
      final count = page.batch.exactCount;
      if (count != null)
        return Right(query.paginate(page.rows, serverCount: count));
      final term = query.search.trim().toLowerCase();
      final rows =
          page.rows.where((row) {
            final open = row.remaining.isPositive;
            return (query.filter == null ||
                    open == (query.filter == DeferredExpenseFilter.open)) &&
                (row.id.toString() == term ||
                    row.name.toLowerCase().contains(term) ||
                    (row.category?.toLowerCase().contains(term) ?? false));
          }).toList()..sort((a, b) {
            final primary = switch (query.sort) {
              DeferredExpenseSort.date => a.date.compareTo(b.date),
              DeferredExpenseSort.document => a.id.compareTo(b.id),
              DeferredExpenseSort.status =>
                (a.remaining.isPositive ? 0 : 1).compareTo(
                  b.remaining.isPositive ? 0 : 1,
                ),
            };
            return primary == 0
                ? b.id.compareTo(a.id)
                : query.ascending
                ? primary
                : -primary;
          });
      return Right(query.paginate(rows));
    } on AppException catch (error) {
      return Left(ExceptionMapper.map(error));
    } on StateError {
      return const Left(UnexpectedFailure());
    }
  }

  Future<void> change(DeferredExpenseQuery query) => applyQueryAndLoad(query);

  @override
  Future<Either<Failure, Unit>> deleteItem(DeferredExpense row) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unavailable;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
