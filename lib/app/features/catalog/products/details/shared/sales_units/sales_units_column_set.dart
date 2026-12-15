import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'sales_units_control_state.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';

class SalesUnitsColumn<T> {
  const SalesUnitsColumn({
    required this.id,
    required this.titleKey,
    required this.displayCellBuilder,
    required this.width,
    required this.controlStateForRow,
    this.editCellBuilder,
    this.sortKey,
  });

  final String id;
  final AppKey titleKey;
  final Widget Function(BuildContext context, T row) displayCellBuilder;
  final Widget Function(BuildContext context, T row)? editCellBuilder;
  final double width;
  final String? sortKey;
  final SalesUnitsControlState Function(T row) controlStateForRow;

  Widget buildCell(BuildContext context, T row, {required bool editing}) {
    final control = controlStateForRow(row);
    if (editing && editCellBuilder != null && control.enabled) {
      return editCellBuilder!(context, row);
    }
    final cell = displayCellBuilder(context, row);
    if (editing && !control.enabled && control.disabledReasonKey != null) {
      return Tooltip(
        message: control.disabledReasonKey!.tr(context: context),
        child: cell,
      );
    }
    return cell;
  }
}

/// Every tab supplies the same fixed identity column plus tab-specific columns.
class SalesUnitsColumnSet<T> {
  SalesUnitsColumnSet({
    required this.identityColumn,
    required List<SalesUnitsColumn<T>> columns,
  }) : columns = List.unmodifiable(columns) {
    if (identityColumn.id != 'identity') {
      throw ArgumentError.value(
        identityColumn.id,
        'identityColumn.id',
        'The fixed identity column id must be identity.',
      );
    }
    final ids = <String>{'identity'};
    for (final column in this.columns) {
      if (!ids.add(column.id)) {
        throw ArgumentError('Duplicate sales-units column id: ${column.id}');
      }
    }
  }

  final SalesUnitsColumn<T> identityColumn;
  final List<SalesUnitsColumn<T>> columns;

  List<SalesUnitsColumn<T>> get allColumns => [
        identityColumn,
        ...columns,
      ];
}
