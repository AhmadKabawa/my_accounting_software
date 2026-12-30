import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';

/// One product and one receiving warehouse. The screen composes these
/// matrices for multiple products/warehouses. Missing variant combinations
/// are disabled and never exported as invoice rows.
class PurchaseVariantMatrix {
  PurchaseVariantMatrix({
    required List<PurchaseVariantOption> variants,
    required this.warehouseId,
    required this.currencyId,
    required int currencyDecimalPlaces,
    required String noColorLabel,
    required String noSizeLabel,
    List<PurchaseInvoiceLineDraft> existingLines = const [],
    Map<int, ({Decimal quantity, Decimal? cost})> entryValues = const {},
  }) {
    if (variants.isEmpty) throw ArgumentError('A matrix requires variants');
    final productId = variants.first.productId;
    if (variants.any((variant) => variant.productId != productId)) {
      throw ArgumentError('A purchase matrix accepts only one product');
    }
    for (final variant in variants) {
      final key = _key(variant);
      if (_variants.containsKey(key)) {
        throw ArgumentError('Duplicate color/size variant coordinate');
      }
      _variants[key] = variant;
    }
    final rows = <String, MatrixAxisItem>{};
    final columns = <String, MatrixAxisItem>{};
    for (final variant in variants) {
      final key = _key(variant);
      rows[key.rowId] = MatrixAxisItem(
        id: key.rowId,
        label: variant.colorName ?? noColorLabel,
      );
      columns[key.columnId] = MatrixAxisItem(
        id: key.columnId,
        label: variant.sizeName ?? noSizeLabel,
      );
    }
    for (final line in existingLines) {
      if (line.warehouseId != warehouseId ||
          !_variants.values.any((variant) => variant.id == line.variantId) ||
          _existing.containsKey(line.variantId)) {
        throw ArgumentError('Existing lines must match matrix variants');
      }
      _existing[line.variantId] = line;
    }
    controller = MatrixController(
      rows: rows.values.toList(growable: false),
      columns: columns.values.toList(growable: false),
      layers: [
        const MatrixLayer(
          id: quantityLayer,
          labelKey: PurchasingInvoiceKeys.quantity,
          kind: MatrixValueKind.money,
          fractionDigits: 4,
        ),
        MatrixLayer(
          id: costLayer,
          labelKey: PurchasingInvoiceKeys.unitCost,
          kind: MatrixValueKind.money,
          fractionDigits: currencyDecimalPlaces,
        ),
      ],
      initialStates: {
        for (final row in rows.keys)
          for (final column in columns.keys)
            MatrixCellKey(
              row,
              column,
            ): _variants.containsKey(MatrixCellKey(row, column))
                ? MatrixCellState.locked
                : MatrixCellState.disabled,
      },
      initialValues: {
        quantityLayer: {
          for (final entry in _variants.entries)
            if (_existing[entry.value.id]
                case final PurchaseInvoiceLineDraft line)
              entry.key: MatrixCellValue(
                line.quantity.toString(),
                MatrixSource.manual,
              )
            else if (entryValues[entry.value.id] case final value?)
              entry.key: MatrixCellValue(
                value.quantity.toString(),
                MatrixSource.manual,
              ),
        },
        costLayer: {
          for (final entry in _variants.entries)
            if (_existing[entry.value.id]
                case final PurchaseInvoiceLineDraft line)
              entry.key: MatrixCellValue(
                line.unitCost.toPlainString(),
                MatrixSource.manual,
              )
            else if (entryValues[entry.value.id]?.cost case final cost?)
              entry.key: MatrixCellValue(cost.toString(), MatrixSource.manual),
        },
      },
    );
  }

  static const quantityLayer = 'quantity';
  static const costLayer = 'unit_cost';

  final int? warehouseId;
  final int currencyId;
  final _variants = <MatrixCellKey, PurchaseVariantOption>{};
  final _existing = <int, PurchaseInvoiceLineDraft>{};
  late final MatrixController controller;

  String uniformValue(String layer) {
    final values = {
      for (final key in controller.activeKeys)
        controller.valueOf(layer, key).text,
    };
    return values.length == 1 ? values.single : '';
  }

  Map<int, String> get costColorGroups => {
    for (final variant in _variants.values)
      if (variant.colorId case final colorId?)
        if (variant.colorName case final name?) colorId: name,
  };

  int costTargetCount(int? colorId) => controller.activeKeys
      .where((key) => colorId == null || key.rowId == colorId.toString())
      .length;

  /// Use the shared matrix operation so an all/color fill is atomic and
  /// undoable, and unavailable color/size coordinates are never targeted.
  MatrixApplyResult fillUnitCost(Decimal value, {int? colorId}) {
    if (value <= Decimal.zero ||
        value.scale > controller.layerOf(costLayer).fractionDigits) {
      return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
    }
    return controller.apply(
      costLayer,
      colorId == null ? const MatrixScope.all() : MatrixScope.row('$colorId'),
      MatrixOperation.setValue,
      input: value.toString(),
      overwrite: MatrixOverwrite.all,
    );
  }

  MatrixApplyResult fillQuantity(Decimal value, {int? colorId}) {
    if (value < Decimal.zero ||
        value.scale > controller.layerOf(quantityLayer).fractionDigits) {
      return const MatrixApplyResult(MatrixApplyStatus.invalidInput);
    }
    return controller.apply(
      quantityLayer,
      colorId == null ? const MatrixScope.all() : MatrixScope.row('$colorId'),
      MatrixOperation.setValue,
      input: value.toString(),
      overwrite: MatrixOverwrite.all,
    );
  }

  /// One HID scan increments quantity for a known active variant.
  bool incrementScannedVariant(int variantId) {
    for (final entry in _variants.entries) {
      if (entry.value.id != variantId) continue;
      final raw = controller.valueOf(quantityLayer, entry.key).text;
      final quantity = raw.isEmpty ? Decimal.zero : _parse(raw);
      if (quantity == null || quantity < Decimal.zero) return false;
      return controller.setCell(
        quantityLayer,
        entry.key,
        (quantity + Decimal.one).toString(),
      );
    }
    return false;
  }

  List<PurchaseInvoiceLineDraft> exportLines({
    Map<int, int> receivingWarehouses = const {},
  }) {
    final lines = <PurchaseInvoiceLineDraft>[];
    for (final entry in _variants.entries) {
      final key = entry.key;
      if (!controller.isActive(key)) continue;
      final rawQuantity = controller.valueOf(quantityLayer, key).text;
      if (rawQuantity.isEmpty) continue;
      final quantity = _parse(rawQuantity);
      if (quantity == null ||
          quantity < Decimal.zero ||
          quantity.scale > controller.layerOf(quantityLayer).fractionDigits) {
        throw ArgumentError('Invalid matrix quantity');
      }
      if (quantity == Decimal.zero) continue;
      final rawCost = controller.valueOf(costLayer, key).text;
      final cost = _parse(rawCost);
      if (cost == null ||
          cost <= Decimal.zero ||
          cost.scale > controller.layerOf(costLayer).fractionDigits) {
        throw ArgumentError('A selected variant needs a positive unit cost');
      }
      final target = receivingWarehouses[entry.value.id] ?? warehouseId;
      if (target == null)
        throw ArgumentError('A receiving warehouse is required');
      final existing = _existing[entry.value.id];
      lines.add(
        PurchaseInvoiceLineDraft(
          id: existing?.id,
          variantId: entry.value.id,
          warehouseId: target,
          quantity: quantity,
          unitCost: Money(cost, currencyId),
          discount: existing?.discount ?? Money.zero(currencyId),
          tax: existing?.tax ?? Money.zero(currencyId),
          taxRateId: existing?.taxRateId,
          notes: existing?.notes,
        ),
      );
    }
    return List.unmodifiable(lines);
  }

  void dispose() => controller.dispose();

  static Decimal? _parse(String value) {
    try {
      return Decimal.parse(value);
    } on FormatException {
      return null;
    }
  }

  static MatrixCellKey _key(PurchaseVariantOption variant) => MatrixCellKey(
    variant.colorId?.toString() ?? 'no-color',
    variant.sizeId?.toString() ?? 'no-size',
  );
}
