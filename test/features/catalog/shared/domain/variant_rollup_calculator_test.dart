import 'package:accounting_software/app/features/catalog/shared/domain/variant_rollup_calculator.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

VariantFact<int> fact(
  int id,
  int color,
  int size,
  String? value, {
  int? currency = 1,
  int? unit,
}) => VariantFact(
  variant: ScopedVariant(id: id, colorId: color, sizeId: size),
  amount: value == null ? null : Decimal.parse(value),
  currencyId: currency,
  unitId: unit,
);

List<VariantFact<int>> matrix(List<String?> values) => [
  for (var index = 0; index < values.length; index++)
    fact(index + 1, index ~/ 2 + 1, index % 2 + 1, values[index]),
];

void main() {
  test('uniform value targets entire product', () {
    final result = VariantRollupCalculator.calculate(
      matrix(['450', '450', '450', '450']),
    );
    expect(result.driver, RollupDriver.uniform);
    expect(result.groups.single.scope, isA<WholeProduct<int>>());
    expect(result.groups.single.count, 4);
    expect(result.missingCount, 0);
  });

  test('detect color, size and color-size in simplest order', () {
    final byColor = VariantRollupCalculator.calculate(
      matrix(['450', '450', '480', '480']),
    );
    expect(byColor.driver, RollupDriver.color);
    expect(byColor.groups.first.scope, isA<ByColors<int>>());
    final bySize = VariantRollupCalculator.calculate(
      matrix(['450', '480', '450', '480']),
    );
    expect(bySize.driver, RollupDriver.size);
    expect(bySize.groups.first.scope, isA<BySizes<int>>());
    final cross = VariantRollupCalculator.calculate(
      matrix(['450', '480', '480', '450']),
    );
    expect(cross.driver, RollupDriver.colorSize);
    // Diagonal values must not target the whole Cartesian intersection.
    expect((cross.groups.first.scope as Variants<int>).ids, {1, 4});
  });

  test('contradictory value within one dimension pair is irregular', () {
    final result = VariantRollupCalculator.calculate([
      fact(1, 1, 1, '450'),
      fact(2, 1, 1, '480'),
    ]);
    expect(result.driver, RollupDriver.irregular);
    expect(result.partitions.single.minimum, Decimal.parse('450'));
    expect(result.partitions.single.maximum, Decimal.parse('480'));
  });

  test('dominant group excludes missing and preserves exact target scope', () {
    final rows = matrix(['450', '450', '450', '480', '450', null]);
    final result = VariantRollupCalculator.calculate(rows);
    expect(result.dominantWithExceptions, isTrue);
    expect(result.exceptionCount, 2);
    expect(result.missingCount, 1);
    expect(
      VariantScopeResolver.resolve(
        result.groups.first.scope,
        rows.map((row) => row.variant),
      ),
      {1, 2, 3, 5},
    );
  });

  test('missing is not zero and currency partitions never combine', () {
    final result = VariantRollupCalculator.calculate([
      fact(1, 1, 1, '450'),
      fact(2, 1, 2, '450', currency: 2),
      fact(3, 2, 1, null),
    ]);
    expect(result.groups, hasLength(2));
    expect(result.partitions, hasLength(2));
    expect(result.missingCount, 1);
    final empty = VariantRollupCalculator.calculate(matrix([null, null]));
    expect(empty.groups, isEmpty);
    expect(empty.missingCount, 2);
  });

  test('additive quantities remain separate by unit and track zero', () {
    final result = VariantRollupCalculator.calculate([
      fact(1, 1, 1, '12', currency: null, unit: 1),
      fact(2, 1, 2, '0', currency: null, unit: 1),
      fact(3, 2, 1, '5', currency: null, unit: 2),
      fact(4, 2, 2, null, currency: null, unit: 2),
    ], kind: RollupMeasureKind.additive);
    final first = result.partitions.firstWhere((item) => item.unitId == 1);
    expect(first.sum, Decimal.parse('12'));
    expect(first.outOfStockCount, 1);
    expect(result.missingCount, 1);
    expect(result.partitions, hasLength(2));
  });

  test('status counts and duplicate measurement guard', () {
    final result = VariantRollupCalculator.calculate([
      const VariantFact(variant: ScopedVariant(id: 1), status: 'ACTIVE'),
      const VariantFact(variant: ScopedVariant(id: 2), status: 'ACTIVE'),
      const VariantFact(variant: ScopedVariant(id: 3), status: 'INACTIVE'),
    ], kind: RollupMeasureKind.status);
    expect(result.groups.first.count, 2);
    expect(result.partitions, isEmpty);
    expect(
      () => VariantRollupCalculator.calculate([
        fact(1, 1, 1, '1'),
        fact(1, 1, 1, '2'),
      ]),
      throwsArgumentError,
    );
  });
}
