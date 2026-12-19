import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/logic/variant_combination_calculator.dart';

void main() {
  const colors = [
    VariantColorOption(key: 'id:1', id: 1, name: 'Navy'),
    VariantColorOption(key: 'id:2', id: 2, name: 'Olive'),
  ];
  const sizes = [
    VariantSizeOption(id: 10, name: 'Small'),
    VariantSizeOption(id: 20, name: 'Medium'),
  ];

  test('empty axes produce no Cartesian combinations', () {
    final result = VariantCombinationCalculator.calculate(
      colors: const [],
      sizes: const [],
      rows: const [],
    );

    expect(result.missingCount, 0);
    expect(result.reactivationCount, 0);
    expect(result.totalToGenerate, 0);
    expect(result.candidates, isEmpty);
    expect(result.exceedsLimit, isFalse);
  });

  test('one empty axis produces no combinations', () {
    final noColors = VariantCombinationCalculator.calculate(
      colors: const [],
      sizes: sizes,
      rows: const [],
    );
    final noSizes = VariantCombinationCalculator.calculate(
      colors: colors,
      sizes: const [],
      rows: const [],
    );

    expect(noColors.totalToGenerate, 0);
    expect(noSizes.totalToGenerate, 0);
  });

  test(
    'active draft pairs are retained for matrix reconciliation but not counted as new',
    () {
      final result = VariantCombinationCalculator.calculate(
        colors: const [VariantColorOption(key: 'id:1', id: 1, name: 'Navy')],
        sizes: const [VariantSizeOption(id: 10, name: 'Small')],
        rows: const [
          VariantDraft(
            tempId: 'draft-1',
            productColorId: 1,
            sizeId: 10,
            sku: 'DRAFT-1',
          ),
        ],
      );

      expect(result.candidates, hasLength(1));
      expect(result.candidates.single.isPreservedDraft, isTrue);
      expect(result.totalToGenerate, 0);
      expect(result.missingCount, 0);
      expect(result.reactivationCount, 0);
    },
  );

  test(
    'partial product excludes active pairs and returns only missing pairs',
    () {
      final result = VariantCombinationCalculator.calculate(
        colors: colors,
        sizes: sizes,
        rows: const [
          VariantDraft(id: 1, productColorId: 1, sizeId: 10, sku: 'A'),
        ],
      );

      expect(result.missingCount, 3);
      expect(result.reactivationCount, 0);
      expect(result.candidates, hasLength(3));
      expect(
        result.candidates.any(
          (item) => item.color?.id == 1 && item.size?.id == 10,
        ),
        isFalse,
      );
    },
  );

  test('inactive saved pair is a reactivation candidate, not a new insert', () {
    final result = VariantCombinationCalculator.calculate(
      colors: colors,
      sizes: sizes,
      rows: const [
        VariantDraft(
          id: 1,
          productColorId: 1,
          sizeId: 10,
          sku: 'A',
          isActive: false,
          isProtected: true,
        ),
      ],
    );

    expect(result.missingCount, 3);
    expect(result.reactivationCount, 1);
    expect(result.totalToGenerate, 4);
    expect(result.candidates.first.existing?.id, 1);
    expect(result.candidates.first.isReactivation, isTrue);
  });

  test('draft color identity matches by temp ID rather than display name', () {
    final result = VariantCombinationCalculator.calculate(
      colors: const [
        VariantColorOption(key: 'draft:navy', tempId: 'navy', name: 'Navy'),
      ],
      sizes: const [VariantSizeOption(id: 10, name: 'Small')],
      rows: const [
        VariantDraft(
          tempId: 'v1',
          productColorTempId: 'navy',
          sizeId: 10,
          sku: 'DRAFT',
        ),
      ],
    );

    expect(result.missingCount, 0);
    expect(result.totalToGenerate, 0);
  });

  test(
    'more than 200 missing/reactivation candidates is blocked by the summary',
    () {
      final manyColors = List<VariantColorOption>.generate(
        21,
        (index) => VariantColorOption(
          key: 'id:${index + 1}',
          id: index + 1,
          name: 'Color ${index + 1}',
        ),
      );
      final manySizes = List<VariantSizeOption>.generate(
        10,
        (index) => VariantSizeOption(id: index + 1, name: 'Size ${index + 1}'),
      );

      final result = VariantCombinationCalculator.calculate(
        colors: manyColors,
        sizes: manySizes,
        rows: const [],
      );

      expect(result.missingCount, 210);
      expect(result.totalToGenerate, 210);
      expect(result.exceedsLimit, isTrue);
      expect(result.limit, 200);
    },
  );

  test('active existing pairs do not count toward the 200-item cap', () {
    final result = VariantCombinationCalculator.calculate(
      colors: colors,
      sizes: sizes,
      rows: const [
        VariantDraft(id: 1, productColorId: 1, sizeId: 10, sku: 'A'),
        VariantDraft(id: 2, productColorId: 1, sizeId: 20, sku: 'B'),
        VariantDraft(id: 3, productColorId: 2, sizeId: 10, sku: 'C'),
      ],
    );

    expect(result.missingCount, 1);
    expect(result.exceedsLimit, isFalse);
  });
}
