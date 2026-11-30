import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/attribute_list_query.dart';

void main() {
  test('attribute sort fields are restricted to supported scalar columns', () {
    const query = AttributeListQuery();
    final sorted = query.withSort(
      field: AttributeSortField.type,
      ascending: false,
    );

    expect(sorted.sortField, AttributeSortField.type);
    expect(sorted.sortAscending, isFalse);
    expect(sorted.page, 1);
    expect(AttributeSortField.tryParse('type'), AttributeSortField.type);
    expect(AttributeSortField.tryParse('usage'), isNull);
    expect(AttributeSortField.tryParse('unknown'), isNull);
    expect(AttributeSortField.values, hasLength(2));
  });

  test('clear resets attribute sort to name ascending', () {
    final query = const AttributeListQuery().withSort(
      field: AttributeSortField.type,
      ascending: false,
    );

    final cleared = query.cleared();
    expect(cleared.sortField, AttributeSortField.name);
    expect(cleared.sortAscending, isTrue);
  });
}
