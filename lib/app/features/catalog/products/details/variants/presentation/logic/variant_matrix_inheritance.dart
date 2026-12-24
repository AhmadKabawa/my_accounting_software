import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/allowed_price_list.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_inheritance.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_rollup_calculator.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import '../../domain/variant_inheritance_copy.dart';
import '../cubit/variant_draft.dart';
import 'variant_matrix_suggestions.dart';

enum InheritanceMeasure { price, cost }

typedef MatrixReferenceKey = (InheritanceMeasure, Object?);

class MatrixReferenceOptions {
  const MatrixReferenceOptions({
    required this.mode,
    required this.suggestedId,
    required this.values,
    required this.targetName,
  });

  final VariantInheritanceMode mode;
  final int? suggestedId;
  final Map<int, VariantInheritanceValue> values;
  final String? targetName;

  static const noCopy = 0;
  int? selectedId(
    Map<MatrixReferenceKey, int> selections,
    MatrixReferenceKey key,
  ) {
    final id = mode == VariantInheritanceMode.chooseReference
        ? selections[key] ?? suggestedId
        : suggestedId;
    return id == noCopy || values.containsKey(id) ? id : null;
  }
}

class VariantMatrixInheritance {
  const VariantMatrixInheritance(
    this.branchId,
    this.priceList,
    this.skus,
    this._measures,
  );
  final int branchId;
  final AllowedPriceList? priceList;
  final Map<int, String> skus;
  final Map<InheritanceMeasure, List<VariantFact<int>>> _measures;

  static Future<Either<Failure, VariantMatrixInheritance>?> load(
    int productId,
    List<VariantDraft> rows,
  ) async {
    if (!sl.isRegistered<AccessCubit>() ||
        !sl.isRegistered<ProductVariantFactsRepository>()) {
      return null;
    }
    final access = sl<AccessCubit>();
    final snapshot = access.state.snapshot;
    final branchId = access.state.selectedBranchId;
    final active = rows.where((row) => row.isActive && row.id != null).toList();
    final canPrice = access.can(const Permission('pricing.manage'));
    final canCost =
        access.can(const Permission('costs.view')) &&
        access.can(const Permission('costs.manage'));
    if (branchId == null || active.isEmpty || (!canPrice && !canCost)) {
      return null;
    }

    final lists = canPrice && sl.isRegistered<AllowedPriceListsRepository>()
        ? await sl<AllowedPriceListsRepository>().load(branchId: branchId)
        : null;
    final list = lists?.fold(
      (_) => null,
      (values) => values.where((list) => list.isDefault).firstOrNull,
    );
    if (list == null && !canCost) {
      return lists?.fold(Left.new, (_) => null);
    }

    final result = await sl<ProductVariantFactsRepository>().load(
      productId,
      branchId: branchId,
      priceListId: list?.id,
    );
    if (!identical(access.state.snapshot, snapshot) ||
        access.state.selectedBranchId != branchId) {
      return const Left(PermissionFailure());
    }
    return result.map((facts) {
      return VariantMatrixInheritance(
        branchId,
        list,
        {for (final row in active) row.id!: row.sku},
        {
          if (list != null)
            InheritanceMeasure.price: _facts(
              active,
              facts,
              InheritanceMeasure.price,
            ),
          if (canCost)
            InheritanceMeasure.cost: _facts(
              active,
              facts,
              InheritanceMeasure.cost,
            ),
        },
      );
    });
  }

  static List<VariantFact<int>> _facts(
    List<VariantDraft> rows,
    Map<int, ProductVariantFacts> facts,
    InheritanceMeasure measure,
  ) => [
    for (final row in rows)
      VariantFact(
        variant: ScopedVariant(
          id: row.id!,
          colorId: row.productColorId,
          sizeId: row.sizeId,
        ),
        amount: measure == InheritanceMeasure.price
            ? facts[row.id]?.price
            : facts[row.id]?.averageCost,
        currencyId: measure == InheritanceMeasure.price
            ? facts[row.id]?.priceCurrencyId
            : facts[row.id]?.costCurrencyId,
      ),
  ];

  MatrixInheritancePlan plan(List<VariantMatrixSuggestion> suggestions) {
    final choices = <MatrixReferenceKey, MatrixReferenceOptions>{};
    final targets =
        <VariantCombination, Map<InheritanceMeasure, MatrixReferenceKey>>{};
    for (final entry in _measures.entries) {
      final facts = entry.value;
      final rolled = VariantRollupCalculator.calculate(facts);
      final references = facts.map((fact) => fact.variant).toList();
      for (final suggestion in suggestions.where(
        (item) => item.existing?.id == null,
      )) {
        final combo = (
          colorKey: suggestion.color?.key,
          sizeId: suggestion.size?.id,
        );
        final key = (
          entry.key,
          switch (rolled.driver) {
            RollupDriver.color => combo.colorKey,
            RollupDriver.size => combo.sizeId,
            _ => null,
          },
        );
        choices.putIfAbsent(key, () {
          final recommendation = VariantInheritance.recommend(
            rollup: rolled,
            referenceVariants: references,
            newVariant: ScopedVariant(
              id: 0,
              colorId: suggestion.color?.id,
              sizeId: suggestion.size?.id,
            ),
          );
          final options = [
            if (recommendation.mode == VariantInheritanceMode.automatic)
              recommendation.suggested!
            else
              ...recommendation.options,
          ];
          int referenceOf(RollupGroup<int> group) =>
              VariantScopeResolver.resolve(group.scope, references).first;
          return MatrixReferenceOptions(
            mode: recommendation.mode,
            suggestedId: recommendation.suggested == null
                ? null
                : referenceOf(recommendation.suggested!),
            values: {
              for (final group in options)
                if (group.value
                    case (final int currencyId, _, final Decimal amount)
                    when entry.key != InheritanceMeasure.price ||
                        amount > Decimal.zero)
                  referenceOf(group): (
                    referenceId: referenceOf(group),
                    amount: amount.toString(),
                    currencyId: currencyId,
                  ),
            },
            targetName: switch (rolled.driver) {
              RollupDriver.color => suggestion.color?.name,
              RollupDriver.size => suggestion.size?.name,
              _ => null,
            },
          );
        });
        (targets[combo] ??= {})[entry.key] = key;
      }
    }
    return MatrixInheritancePlan(this, choices, targets);
  }
}

class MatrixInheritancePlan {
  const MatrixInheritancePlan(this.references, this.choices, this.targets);
  final VariantMatrixInheritance references;
  final Map<MatrixReferenceKey, MatrixReferenceOptions> choices;
  final Map<VariantCombination, Map<InheritanceMeasure, MatrixReferenceKey>>
  targets;

  bool ready(Map<MatrixReferenceKey, int> selections) => choices.entries.every(
    (entry) =>
        entry.value.mode != VariantInheritanceMode.chooseReference ||
        entry.value.values.isEmpty ||
        entry.value.selectedId(selections, entry.key) != null,
  );

  Map<VariantCombination, VariantInheritanceCopy> copies(
    Map<MatrixReferenceKey, int> selections,
    String reason,
  ) {
    VariantInheritanceValue? value(MatrixReferenceKey? key) {
      if (key == null) return null;
      final options = choices[key]!;
      return options.values[options.selectedId(selections, key)];
    }

    final copies = <VariantCombination, VariantInheritanceCopy>{};
    for (final target in targets.entries) {
      final price = value(target.value[InheritanceMeasure.price]);
      final cost = value(target.value[InheritanceMeasure.cost]);
      if (price != null || cost != null) {
        copies[target.key] = (
          branchId: references.branchId,
          priceListId: references.priceList?.id,
          price: price,
          cost: cost,
          reason: reason,
        );
      }
    }
    return copies;
  }
}
