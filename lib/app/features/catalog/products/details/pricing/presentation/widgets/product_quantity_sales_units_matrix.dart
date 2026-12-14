import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

class ProductQuantitySalesUnitsMatrix extends StatefulWidget {
  const ProductQuantitySalesUnitsMatrix({
    super.key,
    required this.rows,
  });

  final List<ProductVariantPricing> rows;

  @override
  State<ProductQuantitySalesUnitsMatrix> createState() =>
      _ProductQuantitySalesUnitsMatrixState();
}

class _ProductQuantitySalesUnitsMatrixState
    extends State<ProductQuantitySalesUnitsMatrix> {
  late MatrixController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _buildController(widget.rows);
  }

  @override
  void didUpdateWidget(covariant ProductQuantitySalesUnitsMatrix oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.rows, widget.rows)) {
      _controller.dispose();
      _controller = _buildController(widget.rows);
    }
  }

  MatrixController _buildController(List<ProductVariantPricing> rows) {
    final colorLabels = <String, String>{};
    final sizeLabels = <String, String>{};
    for (final row in rows) {
      final color = row.colorName?.trim();
      final size = row.sizeName?.trim();
      if (color == null || color.isEmpty || size == null || size.isEmpty) {
        continue;
      }
      colorLabels.putIfAbsent(color.toLowerCase(), () => color);
      sizeLabels.putIfAbsent(size.toLowerCase(), () => size);
    }
    final rowAxes = [
      for (final entry in colorLabels.entries)
        MatrixAxisItem(id: entry.key, label: entry.value),
    ];
    final columnAxes = [
      for (final entry in sizeLabels.entries)
        MatrixAxisItem(id: entry.key, label: entry.value),
    ];
    final values = <MatrixCellKey, MatrixCellValue>{};
    final states = <MatrixCellKey, MatrixCellState>{};
    final rowsByCell = <MatrixCellKey, ProductVariantPricing>{};
    for (final row in rows) {
      final color = row.colorName?.trim().toLowerCase();
      final size = row.sizeName?.trim().toLowerCase();
      if (color == null || color.isEmpty || size == null || size.isEmpty) {
        continue;
      }
      rowsByCell[MatrixCellKey(color, size)] = row;
    }
    for (final color in rowAxes) {
      for (final size in columnAxes) {
        final key = MatrixCellKey(color.id, size.id);
        final row = rowsByCell[key];
        states[key] = row == null
            ? MatrixCellState.disabled
            : MatrixCellState.locked;
        if (row != null) {
          values[key] = MatrixCellValue(
            row.quantityOnHand ?? '—',
            MatrixSource.manual,
          );
        }
      }
    }
    return MatrixController(
      rows: rowAxes,
      columns: columnAxes,
      layers: const [
        MatrixLayer(
          id: 'quantity',
          labelKey: SalesUnitsKeys.availableQtyColumn,
          kind: MatrixValueKind.text,
          readOnly: true,
        ),
      ],
      initialValues: {'quantity': values},
      initialStates: states,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppMatrixEditor(
    controller: _controller,
    layout: AppMatrixLayout.auto,
    readOnly: true,
    showToolbar: false,
    showAxisMenus: false,
  );
}
