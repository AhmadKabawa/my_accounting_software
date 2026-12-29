import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_failures.dart';
import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/variant_matrix_entry/variant_matrix_entry.dart';
import '../../adjustments/domain/count_catalog.dart';
import '../domain/stock_transfer.dart';
import 'transfer_editor_cubit.dart';
import 'transfer_keys.dart';

Future<void> showTransferMatrix(BuildContext context, TransferEditorCubit editor, int product) async {
  final variants = editor.catalog.productVariants(product);
  if (variants.isEmpty) return;
  await showTransactionDialog<bool>(context, (_) => _Matrix(editor: editor, variants: variants));
}

class _Matrix extends StatefulWidget {
  const _Matrix({required this.editor, required this.variants});
  final TransferEditorCubit editor;
  final List<CountVariant> variants;
  @override
  State<_Matrix> createState() => _MatrixState();
}

class _MatrixState extends State<_Matrix> {
  late final MatrixController _controller;
  final _coordinates = <MatrixCellKey, CountVariant>{};
  bool _dirty = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_coordinates.isNotEmpty) return;
    final rows = <String, MatrixAxisItem>{}, columns = <String, MatrixAxisItem>{};
    for (final v in widget.variants) {
      final row = v.colorId?.toString() ?? 'none';
      var col = v.sizeId?.toString() ?? 'none';
      if (_coordinates.containsKey(MatrixCellKey(row, col))) col = '$col:${v.id}';
      rows[row] = MatrixAxisItem(id: row, label: v.color ?? TransferKeys.noColor.tr(context: context));
      columns[col] = MatrixAxisItem(id: col, label: col.contains(':') ? v.label : v.size ?? TransferKeys.noSize.tr(context: context));
      _coordinates[MatrixCellKey(row, col)] = v;
    }
    _controller = MatrixController(
      rows: rows.values.toList(), columns: columns.values.toList(),
      layers: const [
        MatrixLayer(id: 'available', labelKey: TransferKeys.available, kind: MatrixValueKind.money, fractionDigits: 4, readOnly: true),
        MatrixLayer(id: 'requested', labelKey: TransferKeys.requested, kind: MatrixValueKind.money, fractionDigits: 4),
      ],
      initialStates: {
        for (final row in rows.keys)
          for (final col in columns.keys)
            MatrixCellKey(row, col): _coordinates.containsKey(MatrixCellKey(row, col)) ? MatrixCellState.locked : MatrixCellState.disabled,
      },
      initialValues: {
        'available': {
          for (final e in _coordinates.entries)
            if (widget.editor.balances[e.value.id] case final value?)
              e.key: MatrixCellValue(value.toString(), MatrixSource.manual),
        },
        'requested': {
          for (final e in _coordinates.entries)
            if (widget.editor.draft.quantities[e.value.id] case final value?)
              e.key: MatrixCellValue(value.toString(), MatrixSource.manual),
        },
      },
    );
    _controller.addListener(_changed);
  }

  void _changed() => _dirty = true;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EntityEditor(config: EntityEditorConfig(
    titleKey: TransferKeys.product,
    saveLabelKey: TransferKeys.save,
    changes: _controller,
    isDirty: () => _dirty,
    builder: (_, scope) => VariantMatrixEntry(controller: _controller, readOnly: scope.busy),
    onSave: () async {
      if (!widget.editor.canEdit) return const EntityEditorFailure(TransferFailureKeys.warehouseDenied);
      final parsed = <int, Decimal>{};
      for (final e in _coordinates.entries) {
        final text = _controller.valueOf('requested', e.key).text.trim();
        final value = text.isEmpty ? Decimal.zero : Decimal.tryParse(text);
        if (value == null || !validQuantity(value)) return const EntityEditorFailure(TransferFailureKeys.invalidQuantity);
        parsed[e.value.id] = value;
      }
      widget.editor.matrix(parsed);
      return const EntityEditorSuccess(true);
    },
  ));
}
