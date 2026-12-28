import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_shift_context.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';

final class PosExpenseRemote {
  const PosExpenseRemote(this.client);
  final IApiClient client;

  Future<Either<Failure, ExpenseShiftContext>> context(int session) async {
    final result = await _call('pos_expense_context', {'p_session': session});
    return result.flatMap((json) {
      switch (json['status']) {
        case 'SHIFT_CHANGED':
          return const Left(
            ValidationFailure(messageKey: ExpenseKeys.shiftChanged),
          );
        case 'NO_CASH_ACCOUNT':
          return const Left(
            ValidationFailure(messageKey: ExpenseKeys.shiftNoCashAccount),
          );
        case 'AMBIGUOUS_CASH_ACCOUNT':
          return const Left(
            ValidationFailure(messageKey: ExpenseKeys.shiftAmbiguousCash),
          );
        case 'READY' when json['session_id'] == session:
          if (json case {
            'branch_id': final int branch,
            'branch_name': final String branchName,
            'currency_id': final int currency,
            'currency_code': final String code,
            'decimal_places': final int scale,
            'account_id': final int account,
            'account_name': final String accountName,
          }) {
            return Right(
              ExpenseShiftContext(
                session: session,
                branch: branch,
                branchName: branchName,
                account: ExpenseOption(
                  account,
                  accountName,
                  currencyId: currency,
                  cash: true,
                ),
                currency: ExpenseCurrency(currency, code, scale),
              ),
            );
          }
      }
      return const Left(ServerFailure());
    });
  }

  Future<Either<Failure, Unit>> post(int session, int expense) async {
    final result = await _call('pos_post_expense', {
      'p_session': session,
      'p_expense_id': expense,
    });
    return result.flatMap(
      (json) =>
          json['expense_id'] == expense &&
              json['session_id'] == session &&
              json['status'] == 'POSTED'
          ? const Right(unit)
          : const Left(ServerFailure()),
    );
  }

  Future<Either<Failure, Map<String, dynamic>>> _call(
    String name,
    Map<String, Object?> parameters,
  ) async {
    final result = await client.post<Map<String, dynamic>>(
      AppEndpoint('/rest/v1/rpc/$name'),
      data: parameters,
      fromJson: (json) => json,
    );
    return result.when(
      success: Right.new,
      failure: (error) => Left(switch (error) {
        ApiException(errorCode: 'PGRST202') => const ServerFailure(
          messageKey: ExpenseKeys.shiftServiceUnavailable,
        ),
        ApiException(details: 'POS_EXPENSE_SHIFT_CHANGED') =>
          const ValidationFailure(messageKey: ExpenseKeys.shiftChanged),
        _ => ExceptionMapper.map(error),
      }),
    );
  }
}
