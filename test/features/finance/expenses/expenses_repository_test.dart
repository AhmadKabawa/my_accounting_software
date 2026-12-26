import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'expense_test_support.dart';

void main() {
  test('search and reference sorting are part of the server query', () {
    final parameters = ExpensesRepository.listParameters(
      4,
      const ExpenseQuery(
        search: 'receipt',
        sort: ExpenseSort.reference,
        ascending: true,
      ),
    );
    expect(parameters['branch_id'], 'eq.4');
    expect(
      parameters['or'],
      '(reference_number.ilike."*receipt*",notes.ilike."*receipt*")',
    );
    expect(parameters['order'], 'reference_number.asc.nullslast,id.desc');
  });

  test(
    'draft uses the legacy multiplier, never writes server FX snapshots or status for edits',
    () {
      final body = sampleDraft.fields;
      expect(body['exchange_rate'], '0.00006667');
      expect(body['amount'], '123456789012.1234');
      expect(body, isNot(contains('fx_quote')));
      expect(body, isNot(contains('status')));
      expect(body['branch_id'], 4);
    },
  );

  test(
    'inclusive dates and currency-separated amount sort are server parameters',
    () {
      final parameters = ExpensesRepository.listParameters(
        4,
        ExpenseQuery(
          sort: ExpenseSort.amount,
          date: DateTime(2026, 12, 1),
          dateThrough: DateTime(2026, 12, 9),
        ),
      );
      final exclusiveEnd = DateTime(2026, 12, 10).toUtc().toIso8601String();
      expect(parameters['and'], contains('expense_date.lt.$exclusiveEnd'));
      expect(parameters['order'], 'currency_id.asc,amount.desc,id.desc');
    },
  );

  test('list filters remain scoped and stable on server', () {
    final query = ExpenseQuery(
      categoryId: 1,
      accountId: 2,
      status: 'DRAFT',
      date: DateTime(2026, 12, 25),
    );
    final params = ExpensesRepository.listParameters(4, query);
    expect(params['branch_id'], 'eq.4');
    expect(params['expense_category_id'], 'eq.1');
    expect(params['financial_account_id'], 'eq.2');
    expect(params['status'], 'eq.DRAFT');
    expect(params['order'], 'expense_date.desc,id.desc');
    expect(params['and'], contains('expense_date.lt.'));
  });

  test('reversal and attachment use only their RPCs', () async {
    final api = ExpenseApiFake();
    final repository = ExpensesRepository(api);
    when(
      () => api.post<Map<String, dynamic>>(
        const AppEndpoint('/rest/v1/rpc/reverse_expense'),
        data: {'p_expense_id': 8, 'p_reason': 'Correction'},
        fromJson: any(named: 'fromJson'),
      ),
    ).thenAnswer((_) async => const ApiSuccess({'ok': true}));
    when(
      () => api.post<Map<String, dynamic>>(
        const AppEndpoint('/rest/v1/rpc/attach_expense_receipt'),
        data: {'p_expense_id': 8, 'p_path': '4/image.png'},
        fromJson: any(named: 'fromJson'),
      ),
    ).thenAnswer((_) async => const ApiSuccess({'ok': true}));
    expect((await repository.reverse(8, 'Correction')).isRight(), isTrue);
    expect((await repository.attach(8, '4/image.png')).isRight(), isTrue);
  });

  test('receipt size and formats mirror storage policy', () {
    expect(expenseReceiptPolicy.maxBytes, 5242880);
    expect(expenseReceiptPolicy.allowedMimeTypes, {
      'image/jpeg',
      'image/png',
      'image/webp',
    });
  });
}
