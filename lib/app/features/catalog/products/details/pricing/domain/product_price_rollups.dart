import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_rollup_calculator.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';

List<ProductRollup> buildProductPriceRollups({
  required int productId,
  required int priceListId,
  required Iterable<ProductVariantPricing> variants,
}) {
  final active = {
    for (final row in variants)
      if (row.isActive) row.variantId: row,
  };
  if (active.isEmpty) return const [];
  final colors = _dimensions(active.values.map((row) => row.colorName));
  final sizes = _dimensions(active.values.map((row) => row.sizeName));
  final facts = [
    for (final row in active.values)
      VariantFact(
        variant: ScopedVariant(
          id: row.variantId,
          colorId: colors[row.colorName],
          sizeId: sizes[row.sizeName],
        ),
        amount: row.effectiveCurrencyId == null
            ? null
            : Decimal.tryParse(row.effectivePrice ?? ''),
        currencyId: row.effectiveCurrencyId,
      ),
  ];
  final rollup = VariantRollupCalculator.calculate(facts);
  final scoped = facts.map((fact) => fact.variant);
  final currencyIds = rollup.partitions.map((row) => row.currencyId).toSet();
  return [
    if (rollup.driver == RollupDriver.irregular)
      for (final partition in rollup.partitions)
        ProductRollup(
          productId: productId,
          priceListId: priceListId,
          measure: ProductRollupMeasure.price,
          currencyId: partition.currencyId,
          minimum: partition.minimum,
          maximum: partition.maximum,
          distinctCount: rollup.groups
              .where(
                (group) =>
                    (group.value as (int?, int?, Decimal)).$1 ==
                    partition.currencyId,
              )
              .length,
          missingCount: 0,
          variantCount: facts
              .where(
                (fact) =>
                    fact.amount != null &&
                    fact.currencyId == partition.currencyId,
              )
              .length,
          outOfStockCount: 0,
          variantIds: {
            for (final fact in facts)
              if (fact.amount != null &&
                  fact.currencyId == partition.currencyId)
                fact.variant.id,
          },
        )
    else
      for (final group in rollup.groups)
        if (group.value case (final int? currency, _, final Decimal amount))
          ProductRollup(
            productId: productId,
            priceListId: priceListId,
            measure: ProductRollupMeasure.price,
            currencyId: currency,
            minimum: amount,
            maximum: amount,
            distinctCount: 1,
            missingCount: 0,
            variantCount: group.count,
            outOfStockCount: 0,
            variantIds: VariantScopeResolver.resolve(group.scope, scoped),
            scopeLabel: switch (group.scope) {
              WholeProduct() => null,
              ByColors(:final colorIds) => _label(colors, colorIds),
              BySizes(:final sizeIds) => _label(sizes, sizeIds),
              ByColorSize(:final colorIds, :final sizeIds) => [
                _label(colors, colorIds),
                _label(sizes, sizeIds),
              ].join(' · '),
              SingleVariant(:final id) => active[id]?.sku,
              _ => '',
            },
          ),
    if (rollup.missingCount > 0)
      ProductRollup(
        productId: productId,
        priceListId: priceListId,
        measure: ProductRollupMeasure.price,
        currencyId: currencyIds.length == 1 ? currencyIds.single : null,
        distinctCount: 0,
        missingCount: rollup.missingCount,
        variantCount: rollup.missingCount,
        outOfStockCount: 0,
        variantIds: {
          for (final fact in facts)
            if (fact.amount == null) fact.variant.id,
        },
      ),
  ];
}

Map<String, int> _dimensions(Iterable<String?> values) {
  final names = values
      .whereType<String>()
      .where((name) => name.isNotEmpty)
      .toSet();
  return {for (final (index, name) in names.indexed) name: index};
}

String _label(Map<String, int> names, Set<int> ids) => [
  for (final name in names.entries)
    if (ids.contains(name.value)) name.key,
].join(' · ');
