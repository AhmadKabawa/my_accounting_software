import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashbox_queries.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';

void main() {
  test('cashbox currency filter uses the server-side relation', () {
    final filters = CashboxQueries.rows(
      const CashboxQuery(currencyId: 7),
    );

    expect(filters['select'], contains('cashbox_accounts!inner(id)'));
    expect(filters['cashbox_accounts.currency_id'], 'eq.7');
  });

  test('cashbox branch filter is scoped in the server query', () {
    final filters = CashboxQueries.rows(
      const CashboxQuery(branchId: 12),
    );

    expect(filters['branch_id'], 'eq.12');
  });

  test('cashbox list sorts by name and branch, not code', () {
    final filters = CashboxQueries.rows(
      const CashboxQuery(
        sort: SortCriteria.of([
          SortCriterion(CashboxSort.branch, SortDirection.ascending),
        ]),
      ),
    );

    expect(filters['order'], 'branch(name).asc.nullslast,id.asc');
  });
}
