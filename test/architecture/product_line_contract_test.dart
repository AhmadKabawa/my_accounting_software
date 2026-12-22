import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'closed catalog line uses server rollups and never loads variant context',
    () {
      final line = File(
        'lib/app/features/catalog/shared/presentation/line/product_line.dart',
      ).readAsStringSync();
      final list = File(
        'lib/app/features/catalog/products/presentation/cubit/products_list_cubit.dart',
      ).readAsStringSync();
      expect(line, isNot(contains('ProductContextRepository')));
      expect(line, isNot(contains('VariantRollupCalculator.calculate')));
      expect(list, contains('loadRollups'));
      expect(list, isNot(contains('ProductContextRepository')));
    },
  );
  test('sales-unit summary delegates its shared group operations', () {
    final source = File(
      'lib/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart',
    ).readAsStringSync();
    expect(source, contains('VariantRollupCalculator.groupValues'));
    expect(
      source,
      contains('VariantRollupCalculator.dominantWithFewExceptions'),
    );
  });
}
