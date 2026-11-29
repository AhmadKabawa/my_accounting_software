import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/sports/domain/entity/sport_list_query.dart';

void main() {
  test('sort parser accepts both filter and database column keys', () {
    expect(SportSortField.tryParse('order'), SportSortField.order);
    expect(SportSortField.tryParse('sort_order'), SportSortField.order);
  });
}
