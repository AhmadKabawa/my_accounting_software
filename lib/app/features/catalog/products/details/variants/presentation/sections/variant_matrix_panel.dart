import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/domain/product_sku_generator.dart';
import '../cubit/variant_draft.dart';
import '../../domain/variant_unit_record.dart';
import 'variant_matrix_unit_picker.dart';
import '../localization/variants_keys.dart';

class VariantMatrixPanel extends StatefulWidget {
  const VariantMatrixPanel({
    super.key,
    required this.colors,
    required this.sizes,
    required this.rows,
    required this.modelCode,
    required this.units,
    required this.selectedUnitId,
    required this.enabled,
    required this.onUnitChanged,
    required this.onSelectionChanged,
  });

  final int productId;
  final List<VariantColorOption> colors;
  final List<VariantSizeOption> sizes;
  final List<VariantDraft> rows;
  final String modelCode;
  final List<VariantUnitRecord> units;
  final int? selectedUnitId;
  final bool enabled;
  final ValueChanged<int?> onUnitChanged;
  final ValueChanged<List<({String? colorKey, int? sizeId, String sku})>>
  onSelectionChanged;

  @override
  State<VariantMatrixPanel> createState() => _VariantMatrixPanelState();
}

class _VariantMatrixPanelState extends State<VariantMatrixPanel> {
  static const _layerId = 'variant_sku';
  static const _noColorId = '__no_color__';
  static const _noSizeId = '__no_size__';

  late MatrixController _controller;
  bool _initialized = false;
  bool _handlingChange = false;

  List<MatrixAxisItem> get _rowAxes => widget.colors.isEmpty
      ? [MatrixAxisItem(id: _noColorId, label: ProductVariantsKeys.noColor.tr(context: context))]
      : [for (final color in widget.colors) MatrixAxisItem(id: color.key, label: color.name)];

  List<MatrixAxisItem> get _columnAxes => widget.sizes.isEmpty
      ? [MatrixAxisItem(id: _noSizeId, label: ProductVariantsKeys.noSize.tr(context: context))]
      : [for (final size in widget.sizes) MatrixAxisItem(id: size.id.toString(), label: size.name)];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _controller = _buildController();
    _controller.addListener(_onMatrixChanged);
    _initialized = true;
  }

  @override
  void didUpdateWidget(covariant VariantMatrixPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_initialized) return;
    final axesChanged =
        oldWidget.colors != widget.colors || oldWidget.sizes != widget.sizes;
    if (axesChanged) {
      _controller.removeListener(_onMatrixChanged);
      _controller.dispose();
      _controller = _buildController();
      _controller.addListener(_onMatrixChanged);
      return;
    }
    if (oldWidget.rows != widget.rows) _syncRows();
  }

  void _syncRows() {
    _handlingChange = true;
    for (final rowAxis in _controller.rows) {
      for (final columnAxis in _controller.columns) {
        final color = _colorFor(rowAxis.id);
        final sizeId = _sizeFor(columnAxis.id);
        final key = MatrixCellKey(rowAxis.id, columnAxis.id);
        final matches = widget.rows.where((row) => _matches(row, color, sizeId));
        final row = matches.isEmpty ? null : matches.first;
        final cellState = _controller.stateOf(key);

        if (row == null) {
          if (cellState == MatrixCellState.active) {
            _controller.setDisabled([key], disabled: true);
          }
          continue;
        }

        if (row.isProtected) {
          _controller.setCell(_layerId, key, row.sku);
          _controller.setLocked(key, locked: true);
        } else {
          if (cellState == MatrixCellState.disabled) {
            _controller.setDisabled([key], disabled: false);
          } else if (cellState == MatrixCellState.locked) {
            _controller.setLocked(key, locked: false);
          }
          _controller.setCell(_layerId, key, row.sku);
        }
      }
    }
    _handlingChange = false;
  }

  MatrixController _buildController() {
    final rows = _rowAxes;
    final columns = _columnAxes;
    final values = <MatrixCellKey, MatrixCellValue>{};
    final states = <MatrixCellKey, MatrixCellState>{};

    for (final rowAxis in rows) {
      for (final columnAxis in columns) {
        final color = _colorFor(rowAxis.id);
        final sizeId = _sizeFor(columnAxis.id);
        final matching = widget.rows.where((row) => _matches(row, color, sizeId));
        final existing = matching.isEmpty ? null : matching.first;
        final key = MatrixCellKey(rowAxis.id, columnAxis.id);
        if (existing == null) {
          states[key] = MatrixCellState.disabled;
        } else {
          values[key] = MatrixCellValue(existing.sku, MatrixSource.manual);
          states[key] = existing.isProtected
              ? MatrixCellState.locked
              : MatrixCellState.active;
        }
      }
    }

    return MatrixController(
      rows: rows,
      columns: columns,
      layers: const [
        MatrixLayer(
          id: _layerId,
          labelKey: ProductVariantsKeys.manualSku,
          kind: MatrixValueKind.text,
          readOnlyLocked: true,
        ),
      ],
      initialValues: {_layerId: values},
      initialStates: states,
    );
  }

  VariantColorOption? _colorFor(String rowId) {
    if (rowId == _noColorId) return null;
    for (final color in widget.colors) {
      if (color.key == rowId) return color;
    }
    return null;
  }

  int? _sizeFor(String columnId) =>
      columnId == _noSizeId ? null : int.tryParse(columnId);

  bool _matches(VariantDraft row, VariantColorOption? color, int? sizeId) {
    final sameColor = color == null
        ? row.productColorId == null && row.productColorTempId == null
        : row.productColorId != null
            ? row.productColorId == color.id
            : row.productColorTempId == color.tempId;
    return sameColor && row.sizeId == sizeId;
  }

  String _generatedSku(int? sizeId) {
    VariantSizeOption? size;
    for (final option in widget.sizes) {
      if (option.id == sizeId) {
        size = option;
        break;
      }
    }
    final color = _colorFor(_rowAxes.first.id) == null
        ? null
        : widget.colors.firstWhere(
            (option) => option.key == _rowAxes.first.id,
          );
    return ProductSkuGenerator.generateVariant(
      productId: widget.productId,
      modelCode: widget.modelCode,
      colorCode: color?.skuCode,
      colorIdentity: color?.id?.toString() ?? color?.tempId,
      sizeCode: size?.code,
      sizeId: size?.id,
    );
  }

  void _onMatrixChanged() {
    if (_handlingChange || !widget.enabled) return;
    _handlingChange = true;
    final selections = <({String? colorKey, int? sizeId, String sku})>[];

    for (final key in _controller.activeKeys) {
      final color = _colorFor(key.rowId);
      final sizeId = _sizeFor(key.columnId);
      final matching = widget.rows.where((row) => _matches(row, color, sizeId));
      if (matching.any((row) => row.isProtected)) continue;

      var sku = _controller.valueOf(_layerId, key).text;
      if (sku.isEmpty) {
        sku = _generatedSku(sizeId);
        _controller.setCell(_layerId, key, sku, source: MatrixSource.auto);
      }
      selections.add((colorKey: color?.key, sizeId: sizeId, sku: sku));
    }

    _handlingChange = false;
    widget.onSelectionChanged(selections);
  }

  @override
  void dispose() {
    if (_initialized) {
      _controller.removeListener(_onMatrixChanged);
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) return const SizedBox.shrink();
    if (!widget.enabled) {
      return const AppText(ProductVariantsKeys.matrixReadOnly);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VariantMatrixUnitPicker(
          units: widget.units,
          selectedUnitId: widget.selectedUnitId,
          enabled: widget.enabled,
          onChanged: widget.onUnitChanged,
        ),
        SizedBox(height: context.ui.spacing.md),
        AppMatrixEditor(
          controller: _controller,
          layout: AppMatrixLayout.auto,
        ),
      ],
    );
  }
}
