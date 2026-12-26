import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';

class ExpenseReviewRepository {
  const ExpenseReviewRepository(this.api);
  final IApiClient api;

  static Map<String, dynamic> parameters(int branch, ReviewQuery query) => {
    'p_branch_id': branch,
    'review_status': query.reviewed ? 'ilike.REVIEWED' : 'not.ilike.REVIEWED',
    'order': 'expense_date.desc,expense_id.desc',
  };

  Future<Either<Failure, PaginatedResult<ExpenseReview>>> list(int branch, ReviewQuery query) async =>
    (await api.getPaginated<ExpenseReview>(
      const AppEndpoint('/rest/v1/rpc/list_expenses_for_review'),
      queryParameters: parameters(branch, query), page: query.page, limit: query.pageSize,
      fromJson: (j) {
        final currencyId = j['currency_id'] as int;
        final money = Money.fromRaw(j['amount'], currencyId);
        return ExpenseReview(
          id: j['expense_id'] as int, branch: j['branch_id'] as int,
          cashierId: j['cashier_user_id'] as String,
          cashier: (j['cashier_name'] as String?) ?? '',
          category: (j['category_name'] as String?) ?? '',
          money: money,
          currency: ExpenseCurrency(currencyId, j['currency_code'] as String, money.amount.scale),
          date: DateTime.parse(j['expense_date'] as String).toLocal(),
          reviewed: (j['review_status'] as String).toUpperCase() == 'REVIEWED',
          reference: j['reference_number'] as String?, notes: j['notes'] as String?,
        );
      },
    )).toEither();

  Future<Either<Failure, Unit>> mark(int id, String? note) async =>
    (await api.post<Map<String, dynamic>>(const AppEndpoint('/rest/v1/rpc/mark_expense_reviewed'),
      data: {'p_expense_id': id, 'p_note': note}, fromJson: (j) => j)).toEither().map((_) => unit);
}
