import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/expenses/data/pos_expense_remote.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_shift_failure.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_shift_messages.dart';

import 'expense_test_support.dart';

void main() {
  test(
    'context rejects unavailable shifts with typed reasons and UI keys',
    () async {
      final api = ExpenseApiFake();
      final remote = PosExpenseRemote(api);
      const cases = [
        ('SHIFT_CHANGED', ExpenseShiftRejection.changed, ExpenseKeys.shiftChanged),
        (
          'NO_CASH_ACCOUNT',
          ExpenseShiftRejection.noCashAccount,
          ExpenseKeys.shiftNoCashAccount,
        ),
        (
          'AMBIGUOUS_CASH_ACCOUNT',
          ExpenseShiftRejection.ambiguousCashAccount,
          ExpenseKeys.shiftAmbiguousCash,
        ),
      ];
      for (final (status, reason, key) in cases) {
        when(
          () => api.post<Map<String, dynamic>>(
            const AppEndpoint('/rest/v1/rpc/pos_expense_context'),
            data: {'p_session': 7},
            fromJson: any(named: 'fromJson'),
          ),
        ).thenAnswer((_) async => ApiSuccess({'status': status}));
        final result = await remote.context(7);
        final failure = result.fold<Failure>(
          (failure) => failure,
          (_) => throw StateError('Expected rejected context'),
        );
        expect(failure, ExpenseShiftRejected(reason));
        expect(localizeExpenseShiftFailure(failure).messageKey, key);
      }
    },
  );

  test(
    'missing RPC and changed shift posting failures retain precise messages',
    () async {
      final api = ExpenseApiFake();
      final remote = PosExpenseRemote(api);
      when(
        () => api.post<Map<String, dynamic>>(
          const AppEndpoint('/rest/v1/rpc/pos_expense_context'),
          data: {'p_session': 7},
          fromJson: any(named: 'fromJson'),
        ),
      ).thenAnswer(
        (_) async => ApiFailure(ApiException.notFound(errorCode: 'PGRST202')),
      );
      final unavailable = (await remote.context(7)).fold<Failure>(
        (failure) => failure,
        (_) => throw StateError('Expected missing RPC'),
      );
      expect(unavailable, const ExpenseShiftUnavailable());
      expect(
        localizeExpenseShiftFailure(unavailable).messageKey,
        ExpenseKeys.shiftServiceUnavailable,
      );

      when(
        () => api.post<Map<String, dynamic>>(
          const AppEndpoint('/rest/v1/rpc/pos_post_expense'),
          data: {'p_session': 7, 'p_expense_id': 8},
          fromJson: any(named: 'fromJson'),
        ),
      ).thenAnswer(
        (_) async => ApiFailure(
          ApiException.erp(
            errorCode: 'ERP16',
            details: 'POS_EXPENSE_SHIFT_CHANGED',
          ),
        ),
      );
      final changed = (await remote.post(7, 8)).fold<Failure>(
        (failure) => failure,
        (_) => throw StateError('Expected changed shift'),
      );
      expect(changed, const ExpenseShiftRejected(ExpenseShiftRejection.changed));
      expect(
        localizeExpenseShiftFailure(changed).messageKey,
        ExpenseKeys.shiftChanged,
      );
      const network = NetworkFailure();
      expect(localizeExpenseShiftFailure(network), same(network));
    },
  );
}
