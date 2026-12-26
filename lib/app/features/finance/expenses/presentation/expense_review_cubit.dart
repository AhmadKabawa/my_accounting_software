import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';

class ExpenseReviewCubit
    extends PagedListCubit<ExpenseReview, ReviewQuery, PagedMutationKind> {
  ExpenseReviewCubit(
    this.repository,
    this.expenses,
    this.access,
    this.branch,
    FlashMessages messages,
  ) : super(initialQuery: const ReviewQuery(), flashMessages: messages);
  final ExpenseReviewRepository repository;
  final ExpensesRepository expenses;
  final AccessCubit access;
  final int branch;

  @override
  Future<Either<Failure, PaginatedResult<ExpenseReview>>> fetch(
    ReviewQuery query,
  ) async {
    if (!ExpenseReviewAccess.canRead(access, branch))
      return const Left(PermissionFailure());
    final snapshot = access.state.snapshot;
    final result = await repository.list(branch, query);
    return ExpenseReviewAccess.canRead(access, branch) &&
            snapshot == access.state.snapshot
        ? result
        : const Left(PermissionFailure());
  }

  bool canMark(ExpenseReview row) =>
      ExpenseReviewAccess.canMark(access, branch, row);
  Future<void> setReviewed(bool reviewed) async {
    emit(
      state.copyWith(
        query: state.query.copyWith(reviewed: reviewed, page: 1),
        clearResult: true,
        clearFailure: true,
      ),
    );
    await load();
  }

  Future<void> setQuery(ReviewQuery query) => applyQueryAndLoad(query);

  Future<void> setPageSize(int size) =>
      setQuery(state.query.copyWith(page: 1, pageSize: size));

  Future<Either<Failure, Unit>> mark(ExpenseReview row, String? note) async {
    if (!canMark(row)) return const Left(PermissionFailure());
    final current = await expenses.detail(branch, row.id);
    return current.fold((failure) async => Left(failure), (expense) async {
      if (!canMark(row)) return const Left(PermissionFailure());
      if (!expense.canAttach) return const Left(ValidationFailure());
      return repository.mark(row.id, note);
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(ExpenseReview item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
