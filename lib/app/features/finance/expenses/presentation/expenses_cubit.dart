import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';

class ExpensesCubit
    extends PagedListCubit<Expense, ExpenseQuery, PagedMutationKind> {
  ExpensesCubit(
    this.repository,
    this.access,
    this.branch,
    FlashMessages messages,
  ) : super(initialQuery: const ExpenseQuery(), flashMessages: messages);

  final ExpensesRepository repository;
  final AccessCubit access;
  final int branch;
  bool get canWrite => ExpenseAccess.canWrite(access, branch);

  @override
  Future<Either<Failure, PaginatedResult<Expense>>> fetch(
    ExpenseQuery query,
  ) async {
    if (!ExpenseAccess.canRead(access, branch))
      return const Left(PermissionFailure());
    final snapshot = access.state.snapshot;
    final result = await repository.list(branch, query);
    return ExpenseAccess.canRead(access, branch) &&
            snapshot == access.state.snapshot
        ? result
        : const Left(PermissionFailure());
  }

  Future<List<int?>> counts(ExpenseQuery query) {
    final scope = query.copyWith(page: 1, pageSize: 1, unreviewed: false);
    return Future.wait([
      for (final countQuery in [
        scope.copyWith(status: 'DRAFT'),
        scope.copyWith(status: 'POSTED'),
        scope.copyWith(status: 'POSTED', unreviewed: true),
      ])
        fetch(countQuery).then(
          (result) => result.fold(
            (_) => null,
            (page) => page.totalIsExact ? page.totalCount : null,
          ),
        ),
    ]);
  }

  Future<void> setQuery(ExpenseQuery query) => applyQueryAndLoad(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(Expense item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
