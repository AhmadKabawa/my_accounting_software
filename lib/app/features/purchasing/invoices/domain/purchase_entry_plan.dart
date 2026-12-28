import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'purchase_invoice_reference_data.dart';

/// How finely one value (quantity, cost or warehouse) is entered.
/// Coarse levels first: [product] is the default for every value.
enum PurchaseEntryLevel { product, color, size, variant }

enum PurchaseEntryField { quantity, cost, warehouse }

class PurchaseEntryLine extends Equatable {
  const PurchaseEntryLine({
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
  });

  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Decimal unitCost;

  @override
  List<Object?> get props => [variantId, warehouseId, quantity, unitCost];
}

/// Entry of one product's variants. Excluded variants get no data at all.
/// A quantity of zero also skips the variant.
class PurchaseEntryPlan {
  PurchaseEntryPlan({
    required this.variants,
    required this.costDecimals,
    int? defaultWarehouseId,
  }) {
    if (defaultWarehouseId != null) {
      _values[PurchaseEntryField.warehouse]![_product] = '$defaultWarehouseId';
    }
  }

  static const _product = 'p';
  static const quantityDecimals = 4;

  final List<PurchaseVariantOption> variants;
  final int costDecimals;
  final excluded = <int>{};
  final levels = {
    for (final field in PurchaseEntryField.values)
      field: PurchaseEntryLevel.product,
  };
  final _values = {
    for (final field in PurchaseEntryField.values) field: <String, String>{},
  };

  List<PurchaseVariantOption> get included => [
    for (final variant in variants)
      if (!excluded.contains(variant.id)) variant,
  ];

  /// Levels that actually differ for this product.
  List<PurchaseEntryLevel> get availableLevels => [
    PurchaseEntryLevel.product,
    if (variants.map((v) => v.colorId).toSet().length > 1)
      PurchaseEntryLevel.color,
    if (variants.map((v) => v.sizeId).toSet().length > 1)
      PurchaseEntryLevel.size,
    if (variants.length > 1) PurchaseEntryLevel.variant,
  ];

  static String groupKey(
    PurchaseEntryLevel level,
    PurchaseVariantOption variant,
  ) => switch (level) {
    PurchaseEntryLevel.product => _product,
    PurchaseEntryLevel.color => 'c${variant.colorId ?? 0}',
    PurchaseEntryLevel.size => 's${variant.sizeId ?? 0}',
    PurchaseEntryLevel.variant => 'v${variant.id}',
  };

  /// One representative variant per group, among included variants only.
  Map<String, PurchaseVariantOption> groups(PurchaseEntryField field) {
    final result = <String, PurchaseVariantOption>{};
    for (final variant in included) {
      result.putIfAbsent(groupKey(levels[field]!, variant), () => variant);
    }
    return result;
  }

  String value(PurchaseEntryField field, String key) =>
      _values[field]![key] ?? '';

  void setValue(PurchaseEntryField field, String key, String value) =>
      _values[field]![key] = value.trim();

  /// Changing level keeps what was typed: new groups inherit the value of
  /// their representative variant at the old level.
  void setLevel(PurchaseEntryField field, PurchaseEntryLevel level) {
    final before = levels[field]!;
    final seeded = <String, String>{};
    for (final variant in variants) {
      final old = _values[field]![groupKey(before, variant)];
      if (old != null) seeded.putIfAbsent(groupKey(level, variant), () => old);
    }
    levels[field] = level;
    _values[field]!.addAll(seeded);
  }

  /// Prefills from saved lines (one per variant), at the coarsest level that
  /// represents them exactly. Variants without a line start excluded.
  void prefill(
    List<PurchaseEntryLine> lines, {
    Set<int> missingCostVariantIds = const {},
  }) {
    if (lines.isEmpty) return;
    final byVariant = {for (final line in lines) line.variantId: line};
    excluded
      ..clear()
      ..addAll([
        for (final v in variants)
          if (!byVariant.containsKey(v.id)) v.id,
      ]);
    for (final field in PurchaseEntryField.values) {
      String read(PurchaseEntryLine line) => switch (field) {
        PurchaseEntryField.quantity => line.quantity.toString(),
        PurchaseEntryField.cost =>
          missingCostVariantIds.contains(line.variantId)
              ? ''
              : line.unitCost.toString(),
        PurchaseEntryField.warehouse => '${line.warehouseId}',
      };
      for (final level in availableLevels) {
        final values = <String, String>{};
        var exact = true;
        for (final variant in included) {
          final value = read(byVariant[variant.id]!);
          final key = groupKey(level, variant);
          if (values.putIfAbsent(key, () => value) != value) exact = false;
        }
        if (exact) {
          levels[field] = level;
          _values[field]!
            ..clear()
            ..addAll(values);
          break;
        }
      }
    }
  }

  bool incrementScannedVariant(int id) {
    const field = PurchaseEntryField.quantity;
    final variant = included.where((item) => item.id == id).firstOrNull;
    if (variant == null) return false;
    final level = levels[field]!;
    final raw = value(field, groupKey(level, variant));
    final quantity = raw.isEmpty ? Decimal.zero : Decimal.tryParse(raw);
    if (quantity == null ||
        quantity < Decimal.zero ||
        quantity.scale > quantityDecimals)
      return false;
    final target = variants.length > 1 ? PurchaseEntryLevel.variant : level;
    if (target != level) setLevel(field, target);
    setValue(
      field,
      groupKey(target, variant),
      (quantity + Decimal.one).toString(),
    );
    return true;
  }

  /// Number of included variants that still miss a valid value.
  int get incompleteCount => included.where((v) => _resolve(v) == null).length;

  /// Null while any included variant is incomplete or nothing would be added.
  List<PurchaseEntryLine>? build() {
    final lines = <PurchaseEntryLine>[];
    for (final variant in included) {
      final line = _resolve(variant);
      if (line == null) return null;
      if (line.quantity > Decimal.zero) lines.add(line);
    }
    return lines.isEmpty ? null : lines;
  }

  PurchaseEntryLine? _resolve(PurchaseVariantOption variant) {
    String read(PurchaseEntryField field) =>
        value(field, groupKey(levels[field]!, variant));
    final quantity = Decimal.tryParse(read(PurchaseEntryField.quantity));
    if (quantity == null ||
        quantity < Decimal.zero ||
        quantity.scale > quantityDecimals) {
      return null;
    }
    final skipped = quantity == Decimal.zero;
    final cost = Decimal.tryParse(read(PurchaseEntryField.cost));
    final warehouse = int.tryParse(read(PurchaseEntryField.warehouse));
    if (!skipped &&
        (cost == null ||
            cost <= Decimal.zero ||
            cost.scale > costDecimals ||
            warehouse == null)) {
      return null;
    }
    return PurchaseEntryLine(
      variantId: variant.id,
      warehouseId: warehouse ?? 0,
      quantity: quantity,
      unitCost: cost ?? Decimal.zero,
    );
  }
}
