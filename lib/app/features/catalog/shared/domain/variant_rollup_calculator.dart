import 'package:decimal/decimal.dart';
import 'variant_scope.dart';

enum RollupDriver { uniform, color, size, colorSize, irregular }

enum RollupMeasureKind { value, additive, status }

/// A single already-authorized measurement. Unit/currency partitions must not
/// be added or compared against each other. Null means missing, never zero.
final class VariantFact<T> {
  const VariantFact({
    required this.variant,
    this.amount,
    this.currencyId,
    this.unitId,
    this.status,
  });

  final ScopedVariant<T> variant;
  final Decimal? amount;
  final int? currencyId;
  final int? unitId;
  final String? status;

  Object? valueFor(RollupMeasureKind kind) => kind == RollupMeasureKind.status
      ? status
      : amount == null
      ? null
      : (currencyId, unitId, amount!);
}

final class RollupGroup<T> {
  const RollupGroup({
    required this.value,
    required this.count,
    required this.scope,
  });

  final Object value;
  final int count;
  final VariantScope<T> scope;
}

final class RollupPartition {
  const RollupPartition({
    required this.currencyId,
    required this.unitId,
    required this.minimum,
    required this.maximum,
    required this.sum,
    required this.outOfStockCount,
  });

  final int? currencyId;
  final int? unitId;
  final Decimal minimum;
  final Decimal maximum;
  final Decimal? sum;
  final int outOfStockCount;
}

final class MeasureRollup<T> {
  const MeasureRollup({
    required this.kind,
    required this.driver,
    required this.groups,
    required this.partitions,
    required this.missingCount,
    required this.variantCount,
    required this.dominantWithExceptions,
  });

  final RollupMeasureKind kind;
  final RollupDriver driver;
  final List<RollupGroup<T>> groups;
  final List<RollupPartition> partitions;
  final int missingCount;
  final int variantCount;
  final bool dominantWithExceptions;

  int get exceptionCount =>
      groups.isEmpty ? missingCount : variantCount - groups.first.count;
}

/// Display-only calculation: no pricing, valuation, or write policy.
abstract final class VariantRollupCalculator {
  /// Stable value grouping shared with the existing sales-unit summary.
  static List<MapEntry<V, List<R>>> groupValues<R, V>(
    Iterable<R> rows,
    V? Function(R) valueOf,
    int Function(V, V) compare,
  ) {
    final grouped = <V, List<R>>{};
    for (final row in rows) {
      final value = valueOf(row);
      if (value != null) grouped.putIfAbsent(value, () => []).add(row);
    }
    return grouped.entries.toList()..sort((a, b) {
      final count = b.value.length.compareTo(a.value.length);
      return count != 0 ? count : compare(a.key, b.key);
    });
  }

  static bool dominantWithFewExceptions(
    Iterable<int> groupCounts,
    int missingCount,
  ) {
    if (groupCounts.isEmpty || missingCount > 3) return false;
    final dominant = groupCounts.first;
    final exceptions = groupCounts.skip(1).fold(missingCount, (a, b) => a + b);
    return dominant > exceptions && exceptions <= 3;
  }

  static MeasureRollup<T> calculate<T>(
    Iterable<VariantFact<T>> facts, {
    RollupMeasureKind kind = RollupMeasureKind.value,
  }) {
    final byId = <T, VariantFact<T>>{};
    for (final fact in facts) {
      if (byId.containsKey(fact.variant.id)) {
        throw ArgumentError('Duplicate variant measurement');
      }
      byId[fact.variant.id] = fact;
    }
    final rows = byId.values.toList(growable: false);
    final present = rows.where((row) => row.valueFor(kind) != null).toList();
    final missing = rows.length - present.length;
    final entries = groupValues(
      present,
      (row) => row.valueFor(kind),
      _compareValues,
    );
    final driver = _driver(present, kind, entries.length);
    final groups = [
      for (final entry in entries)
        RollupGroup<T>(
          value: entry.key,
          count: entry.value.length,
          scope: _scope(entry.value, rows, driver),
        ),
    ];
    return MeasureRollup(
      kind: kind,
      driver: driver,
      groups: List.unmodifiable(groups),
      partitions: List.unmodifiable(_partitions(present, kind)),
      missingCount: missing,
      variantCount: rows.length,
      dominantWithExceptions:
          groups.length > 1 &&
          dominantWithFewExceptions(
            groups.map((group) => group.count),
            missing,
          ),
    );
  }

  static int _compareValues(Object a, Object b) {
    if (a is (int?, int?, Decimal) && b is (int?, int?, Decimal)) {
      final currency = (a.$1 ?? -1).compareTo(b.$1 ?? -1);
      if (currency != 0) return currency;
      final unit = (a.$2 ?? -1).compareTo(b.$2 ?? -1);
      return unit != 0 ? unit : a.$3.compareTo(b.$3);
    }
    return a.toString().compareTo(b.toString());
  }

  static RollupDriver _driver<T>(
    List<VariantFact<T>> rows,
    RollupMeasureKind kind,
    int distinct,
  ) {
    if (distinct == 0) return RollupDriver.irregular;
    if (distinct == 1) return RollupDriver.uniform;
    bool matchesBy(Object? Function(ScopedVariant<T>) dimension) {
      final values = <Object, Object>{};
      for (final row in rows) {
        final key = dimension(row.variant);
        if (key == null) return false;
        final amount = row.valueFor(kind)!;
        if (values.containsKey(key) && values[key] != amount) return false;
        values[key] = amount;
      }
      return true;
    }

    if (matchesBy((v) => v.colorId)) return RollupDriver.color;
    if (matchesBy((v) => v.sizeId)) return RollupDriver.size;
    if (matchesBy(
      (v) =>
          v.colorId == null || v.sizeId == null ? null : (v.colorId, v.sizeId),
    )) {
      return RollupDriver.colorSize;
    }
    return RollupDriver.irregular;
  }

  static VariantScope<T> _scope<T>(
    List<VariantFact<T>> group,
    List<VariantFact<T>> all,
    RollupDriver driver,
  ) {
    final ids = group.map((row) => row.variant.id).toSet();
    if (ids.length == all.length) return WholeProduct<T>();
    final colors = group.map((row) => row.variant.colorId).toSet();
    final sizes = group.map((row) => row.variant.sizeId).toSet();
    final VariantScope<T>? candidate = switch (driver) {
      RollupDriver.color when !colors.contains(null) => ByColors<T>(
        colors.cast<int>(),
      ),
      RollupDriver.size when !sizes.contains(null) => BySizes<T>(
        sizes.cast<int>(),
      ),
      RollupDriver.colorSize
          when !colors.contains(null) && !sizes.contains(null) =>
        ByColorSize<T>(colors.cast<int>(), sizes.cast<int>()),
      _ => null,
    };
    if (candidate != null) {
      final resolved = VariantScopeResolver.resolve(
        candidate,
        all.map((row) => row.variant),
      );
      if (resolved.length == ids.length && resolved.containsAll(ids)) {
        return candidate;
      }
    }
    return ids.length == 1 ? SingleVariant<T>(ids.single) : Variants<T>(ids);
  }

  static List<RollupPartition> _partitions<T>(
    List<VariantFact<T>> rows,
    RollupMeasureKind kind,
  ) {
    if (kind == RollupMeasureKind.status) return const [];
    final grouped = <(int?, int?), List<Decimal>>{};
    for (final row in rows) {
      grouped
          .putIfAbsent((row.currencyId, row.unitId), () => [])
          .add(row.amount!);
    }
    return [
      for (final entry in grouped.entries)
        _partition(entry.key, entry.value, kind),
    ];
  }

  static RollupPartition _partition(
    (int?, int?) key,
    List<Decimal> values,
    RollupMeasureKind kind,
  ) {
    final sorted = [...values]..sort();
    return RollupPartition(
      currencyId: key.$1,
      unitId: key.$2,
      minimum: sorted.first,
      maximum: sorted.last,
      sum: kind == RollupMeasureKind.additive
          ? values.fold<Decimal>(Decimal.zero, (a, b) => a + b)
          : null,
      outOfStockCount: kind == RollupMeasureKind.additive
          ? values.where((value) => value <= Decimal.zero).length
          : 0,
    );
  }
}
