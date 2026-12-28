import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_list_query.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_shift_read_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements IApiClient {}

class _Repository extends PosRepository {
  _Repository(this.responses) : super(_Api());
  final Map<String, PosJson> responses;
  final calls = <(String, PosJson)>[];

  @override
  Future<PosJson> rpc(String name, PosJson args) async {
    calls.add((name, args));
    return responses[name]!;
  }
}

void main() {
  test('expense query and counts stay typed and server-paged', () async {
    final repo = _Repository({
      'pos_my_shift_expenses': {
        'total_count': 17,
        'unreviewed_count': 3,
        'rows': [
          {
            'id': 5, 'reference': 'EXP-5', 'category': 'Rent',
            'expense_date': '2026-12-27', 'amount': '123456789.1234',
            'currency_id': 2, 'decimal_places': 4,
            'currency_code': 'SYP', 'review_status': 'UNREVIEWED',
          },
        ],
      },
    });
    final PosShiftReadRepository contract = repo;
    final result = await contract.shiftExpenses(7, const PosListQuery(
      sort: PosListSort.reference, search: 'rent', page: 2, pageSize: 10,
    ));
    expect(repo.calls.single.$1, 'pos_my_shift_expenses');
    expect(repo.calls.single.$2, {
      'p_session': 7, 'p_search': 'rent', 'p_sort': 'reference_desc',
      'p_limit': 10, 'p_offset': 10,
    });
    expect(result.counts, [17, 3]);
    expect(result.page.currentPage, 2);
    expect(result.page.items.single.amount.amount.toString(), '123456789.1234');
    expect(result.page.items.single.currency.currencyId, 2);
  });

  test('options expose typed identity and exact total without raw JSON', () async {
    final repo = _Repository({
      'pos_shift_history_options': {
        'total_count': 20, 'rows': [{'id': '8', 'label': 'Till 8'}],
      },
    });
    final result = await repo.shiftHistoryOptions(PosShiftOptionKind.terminal, 'Till', 10);
    expect(repo.calls.single.$1, 'pos_shift_history_options');
    expect(repo.calls.single.$2, {
      'p_kind': 'terminal', 'p_search': 'Till', 'p_offset': 10,
    });
    expect(result.totalCount, 20);
    expect(result.rows.single.id, '8');
    expect(result.rows.single.label, 'Till 8');
  });

  test('malformed transport results fail at the data boundary', () async {
    final repo = _Repository({'pos_shift_history': {'total_count': 'invalid'}});
    await expectLater(repo.shiftHistory(const PosListQuery(sort: PosListSort.opened)),
      throwsA(isA<ServerFailure>()));
  });

  test('wrong session is rejected before requesting any balance projection', () async {
    final repo = _Repository({
      'pos_shift_history_entry': {
        'pos_session_id': 8, 'branch_id': 1, 'cashier_username': null,
        'terminal_name': 'Till', 'status': 'OPEN',
        'opened_at': '2026-12-27T09:00:00Z', 'closed_at': null,
        'invoices_count': 0, 'can_view_balances': true,
      },
    });
    await expectLater(repo.shiftHistoryDetail(7), throwsA(isA<ServerFailure>()));
    expect(repo.calls.map((call) => call.$1), ['pos_shift_history_entry']);
  });
}
