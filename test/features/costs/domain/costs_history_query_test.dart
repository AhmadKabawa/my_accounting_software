import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';

void main() {
  test('history query starts with no filters and first page', () {
    const query = CostsHistoryQuery();
    expect(query.page, 1);
    expect(query.search, isEmpty);
    expect(query.hasActiveFilters, isFalse);
  });

  test('target and date filters reset pagination', () {
    final query = const CostsHistoryQuery(page: 4).copyWith(
      targetType: 'VARIANT',
      from: DateTime.utc(2026, 1, 1),
      to: DateTime.utc(2026, 1, 31),
      page: 1,
    );
    expect(query.page, 1);
    expect(query.targetType, 'VARIANT');
    expect(query.hasActiveFilters, isTrue);
  });

  test('clear removes history filters and preserves page size', () {
    const query = CostsHistoryQuery(
      page: 3,
      pageSize: 50,
      targetType: 'PRODUCT',
    );
    final cleared = query.cleared();
    expect(cleared.page, 1);
    expect(cleared.pageSize, 50);
    expect(cleared.targetType, isNull);
  });
}
