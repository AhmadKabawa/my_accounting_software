import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';

enum PayrollMovement { pay, advance, apply }

class PayrollRemote {
  const PayrollRemote(this.api);
  final IApiClient api;

  Future<ApiResult<PayrollData>> read(int branch, DateTime? month) => api.post(
    const AppEndpoint('/rest/v1/rpc/get_payroll'),
    data: {
      'p_branch': branch,
      'p_month': month == null ? null : DateOnly.toApiString(month),
    },
    fromJson: PayrollData.fromJson,
  );

  Future<ApiResult<PayrollData>> page(int branch, PayrollQuery query) async {
    final data = await api.post(
      const AppEndpoint('/rest/v1/rpc/get_payroll_month_page'),
      data: {
        'p_branch': branch,
        'p_month': query.month == null
            ? null
            : DateOnly.toApiString(query.month!),
        'p_search': query.search.trim(),
        'p_employee': query.employee,
        'p_status': query.filter?.name,
        'p_sort': query.sort.name,
        'p_ascending': query.ascending,
        'p_page': query.page,
        'p_limit': query.pageSize,
      },
      fromJson: PayrollData.fromJson,
    );
    if (data case ApiFailure<PayrollData>(
      exception: final ApiException error,
    ) when error.statusCode == 404 && error.errorCode == 'PGRST202') {
      return read(branch, query.month);
    }
    return data;
  }

  Future<ApiResult<int>> save(
    int branch,
    int employee,
    Money amount,
    int dueDay,
  ) => api.post(
    const AppEndpoint('/rest/v1/rpc/save_employee_salary'),
    data: {
      'p_branch': branch,
      'p_employee': employee,
      'p_currency': amount.currencyId,
      'p_amount': amount.toPlainString(),
      'p_due_day': dueDay,
    },
  );

  Future<ApiResult<int>> accrue(int branch, int employee, DateTime month) =>
      api.post(
        const AppEndpoint('/rest/v1/rpc/post_salary_accrual'),
        data: {
          'p_branch': branch,
          'p_employee': employee,
          'p_month': DateOnly.toApiString(month),
        },
      );

  Future<ApiResult<int>> move({
    required int branch,
    required int employee,
    required PayrollMovement movement,
    required DateTime date,
    required Money amount,
    required String request,
    int? accrual,
    int? account,
    int? advance,
  }) => api.post(
    const AppEndpoint('/rest/v1/rpc/post_payroll_movement'),
    data: {
      'p_branch': branch,
      'p_employee': employee,
      'p_kind': movement.name.toUpperCase(),
      'p_date': DateOnly.toApiString(date),
      'p_amount': amount.toPlainString(),
      'p_request': request,
      'p_accrual': accrual,
      'p_account': account,
      'p_advance': advance,
    },
  );
}
