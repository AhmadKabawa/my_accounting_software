import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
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

  static Map<String, dynamic> parameters(int branch, ReviewQuery query) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final start = query.start;
    final end = query.end ?? start;
    final direction = query.ascending ? 'asc' : 'desc';
    final order = switch (query.sort) {
      ExpenseSort.date => 'expense_date.$direction',
      ExpenseSort.reference => 'reference_number.$direction.nullslast',
      ExpenseSort.amount => 'currency_id.asc,amount.$direction',
      ExpenseSort.status => 'review_status.$direction',
    };
    return {
      'p_branch_id': branch,
      'review_status': query.reviewed ? 'ilike.REVIEWED' : 'not.ilike.REVIEWED',
      'order': '$order,expense_id.desc',
      if (term.isNotEmpty)
        'or':
            '(reference_number.ilike."*$term*",notes.ilike."*$term*",cashier_name.ilike."*$term*")',
      if (start != null && end != null)
        'and':
            '(expense_date.gte.${DateTime(start.year, start.month, start.day).toUtc().toIso8601String()},'
            'expense_date.lt.${DateTime(end.year, end.month, end.day + 1).toUtc().toIso8601String()})',
    };
  }

  Future<Either<Failure, PaginatedResult<ExpenseReview>>> list(
    int branch,
    ReviewQuery query,
  ) async {
    final result = (await api.getPaginated<ExpenseReview>(
      const AppEndpoint('/rest/v1/rpc/list_expenses_for_review'),
      queryParameters: parameters(branch, query),
      page: query.page,
      limit: query.pageSize,
      fromJson: (j) {
        final currencyId = j['currency_id'] as int;
        final money = Money.fromRaw(j['amount'], currencyId);
        return ExpenseReview(
          id: j['expense_id'] as int,
          branch: j['branch_id'] as int,
          cashierId: j['cashier_user_id'] as String,
          cashier: (j['cashier_name'] as String?) ?? '',
          category: (j['category_name'] as String?) ?? '',
          money: money,
          currency: ExpenseCurrency(
            currencyId,
            j['currency_code'] as String,
            money.amount.scale,
          ),
          date: DateTime.parse(j['expense_date'] as String).toLocal(),
          reviewed: (j['review_status'] as String).toUpperCase() == 'REVIEWED',
          reference: j['reference_number'] as String?,
          notes: j['notes'] as String?,
          sessionId: j['pos_session_id'] as int?,
        );
      },
    )).toEither();
    return result.fold<
      Future<Either<Failure, PaginatedResult<ExpenseReview>>>
    >((e) async => Left(e), (page) async {
      if (page.items.isEmpty) return Right(page);
      // The review RPC exposes IDs, but not session timestamps or reviewer names.
      // Optional RLS-scoped enrichment must never expose an identifier as a name.
      final sessions = page.items
          .map((row) => row.sessionId)
          .whereType<int>()
          .toSet();
      final opened = <int, DateTime?>{};
      if (sessions.isNotEmpty) {
        final rows = await _metadata('pos_sessions', {
          'select': 'id,opened_at',
          'id': 'in.(${sessions.join(',')})',
        });
        for (final row in rows) {
          opened[row['id'] as int] = DateTime.tryParse(
            row['opened_at'].toString(),
          )?.toLocal();
        }
      }
      final reviews = <int, Map<String, dynamic>>{};
      if (query.reviewed) {
        final rows = await _metadata('expenses', {
          'select': 'id,reviewed_at,reviewer:users!reviewed_by(username)',
          'branch_id': 'eq.$branch',
          'id': 'in.(${page.items.map((r) => r.id).join(',')})',
        });
        for (final row in rows) {
          reviews[row['id'] as int] = row;
        }
      }
      return Right(
        page.copyWith(
          items: [
            for (final row in page.items)
              row.withMetadata(
                opened: opened[row.sessionId],
                reviewedAt: DateTime.tryParse(
                  reviews[row.id]?['reviewed_at']?.toString() ?? '',
                )?.toLocal(),
                reviewer:
                    (reviews[row.id]?['reviewer'] as Map?)?['username']
                        as String?,
              ),
          ],
        ),
      );
    });
  }

  Future<List<Map<String, dynamic>>> _metadata(
    String table,
    Map<String, dynamic> parameters,
  ) async {
    final result = await api.get<List<Map<String, dynamic>>>(
      AppEndpoint('/rest/v1/$table'),
      queryParameters: parameters,
      fromJsonList: (rows) =>
          rows.map((r) => Map<String, dynamic>.from(r as Map)).toList(),
    );
    return result.toEither().getOrElse(() => []);
  }

  Future<Either<Failure, Unit>> mark(int id, String? note) async =>
      (await api.post<Map<String, dynamic>>(
        const AppEndpoint('/rest/v1/rpc/mark_expense_reviewed'),
        data: {'p_expense_id': id, 'p_note': note},
        fromJson: (j) => j,
      )).toEither().map((_) => unit);
}
