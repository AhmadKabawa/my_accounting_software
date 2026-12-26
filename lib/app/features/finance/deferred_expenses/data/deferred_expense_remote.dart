import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import '../domain/deferred_expense_query.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/domain/deferred_expense.dart';

class DeferredExpenseRemote {
  const DeferredExpenseRemote(this.api);
  final IApiClient api;

  Future<ApiResult<DeferredExpenseBatch>> read(int branch, {int? before}) =>
      api.post(
        const AppEndpoint('/rest/v1/rpc/get_deferred_expenses'),
        data: {'p_branch': branch, 'p_before': before},
        fromJson: DeferredExpenseBatch.fromJson,
      );

  Future<({DeferredExpenseBatch batch, List<DeferredExpense> rows})> page(
    int branch,
    DeferredExpenseQuery query,
  ) async {
    final result = await api.post(
      const AppEndpoint('/rest/v1/rpc/get_deferred_expense_page'),
      data: {'p_branch': branch, ...query.parameters},
      fromJson: DeferredExpenseBatch.fromJson,
    );
    if (result case ApiSuccess(:final data))
      return (batch: data, rows: data.documents);
    final error = (result as ApiFailure<DeferredExpenseBatch>).exception;
    if (error is! ApiException || error.statusCode != 404) throw error;

    final first = (await read(
      branch,
    )).when(success: (batch) => batch, failure: (error) => throw error);
    final rows = <DeferredExpense>[...first.documents];
    var batch = first;
    while (batch.hasNext) {
      final before = rows.last.id;
      batch = (await read(
        branch,
        before: before,
      )).when(success: (value) => value, failure: (error) => throw error);
      if (batch.documents.any((row) => row.id >= before)) {
        throw StateError('Invalid deferred expense cursor');
      }
      rows.addAll(batch.documents);
    }
    return (batch: first, rows: rows);
  }

  Future<ApiResult<int>> post({
    required int branch,
    required int category,
    required Money money,
    required DateTime date,
    required String description,
    required String requestId,
  }) => api.post(
    const AppEndpoint('/rest/v1/rpc/post_deferred_expense'),
    data: {
      'p_branch': branch,
      'p_category': category,
      'p_currency': money.currencyId,
      'p_date': DateOnly.toApiString(date),
      'p_amount': money.toPlainString(),
      'p_notes': description,
      'p_request': requestId,
    },
  );

  Future<ApiResult<int>> settle({
    required int branch,
    required int accrual,
    required int account,
    required Money source,
    required DateTime date,
    required String requestId,
  }) => api.post(
    const AppEndpoint('/rest/v1/rpc/settle_deferred_expense'),
    data: {
      'p_branch': branch,
      'p_accrual': accrual,
      'p_account': account,
      'p_date': DateOnly.toApiString(date),
      'p_amount': source.toPlainString(),
      'p_request': requestId,
    },
  );
}
