import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_inheritance.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_rollup_calculator.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';

void main() {
  const refs = [
    ScopedVariant(id: 1, colorId: 10, sizeId: 100),
    ScopedVariant(id: 2, colorId: 10, sizeId: 200),
    ScopedVariant(id: 3, colorId: 20, sizeId: 100),
    ScopedVariant(id: 4, colorId: 20, sizeId: 200),
  ];
  VariantInheritance<int> recommend(
    List<String?> amounts,
    ScopedVariant<int> next, {
    bool mixedCurrency = false,
  }) {
    final rollup = VariantRollupCalculator.calculate([
      for (var index = 0; index < refs.length; index++)
        VariantFact(
          variant: refs[index],
          currencyId: mixedCurrency && index == 0 ? 2 : 1,
          amount: amounts[index] == null
              ? null
              : Decimal.parse(amounts[index]!),
        ),
    ]);
    return VariantInheritance.recommend(
      rollup: rollup,
      referenceVariants: refs,
      newVariant: next,
    );
  }

  test(
    'complete uniform can be inherited; missing or mixed currency cannot',
    () {
      const next = ScopedVariant(id: 5, colorId: 30, sizeId: 100);
      final result = recommend(['450', '450', '450', '450'], next);
      expect(result.mode, VariantInheritanceMode.automatic);
      expect(result.suggested!.value, (1, null, Decimal.parse('450')));
      expect(
        recommend(['450', '450', null, '450'], next).mode,
        VariantInheritanceMode.none,
      );
      expect(
        recommend(['450', '450', '450', '450'], next, mixedCurrency: true).mode,
        VariantInheritanceMode.none,
      );
    },
  );
  test('color requires explicit reference with same color suggested', () {
    const next = ScopedVariant(id: 5, colorId: 20, sizeId: 300);
    final result = recommend(['450', '450', '480', '480'], next);
    expect(result.mode, VariantInheritanceMode.chooseReference);
    expect(result.suggested!.value, (1, null, Decimal.parse('480')));
    expect(result.options, hasLength(2));
    expect(
      recommend([
        '450',
        '450',
        '480',
        '480',
      ], const ScopedVariant(id: 6, colorId: 30, sizeId: 100)).suggested,
      isNull,
    );
  });
  test('color-size changes are not inherited automatically', () {
    final result = recommend([
      '450',
      '470',
      '480',
      '490',
    ], const ScopedVariant(id: 5, colorId: 10, sizeId: 300));
    expect(result.mode, VariantInheritanceMode.none);
  });
}
