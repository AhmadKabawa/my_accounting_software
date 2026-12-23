import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_density_scope.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table_layout.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'data_row_expansion.dart';

export 'data_row_expansion.dart';
export 'data_table_layout.dart';
export 'data_table_style.dart';

part 'data_table_observed_value.part.dart';
part 'data_table_cells.part.dart';
part 'data_table_row.part.dart';
part 'data_table_pinned.part.dart';

enum DataTableColumnPriority { primary, secondary, hiddenOnMobile }

/// Column metadata is independent of the row model and data source.
class DataTableColumn<T> {
  const DataTableColumn({
    required this.labelKey,
    required this.cellBuilder,
    this.sortKey,
    this.priority = DataTableColumnPriority.secondary,
    this.flex = 1,
    this.pinnedWidth,
    this.numeric = false,
    this.labelText,
    this.loading = false,
  });

  final AppKey labelKey;

  /// Runtime header (user data, e.g. a price list name); replaces [labelKey].
  final String? labelText;

  /// Shows a compact progress mark beside the header while this column loads.
  final bool loading;
  final Widget Function(BuildContext context, T row) cellBuilder;
  final String? sortKey;
  final DataTableColumnPriority priority;
  final int flex;

  /// Optional token-resolved width in a horizontally scrolling pinned table.
  final double? pinnedWidth;
  final bool numeric;
  bool get sortable => sortKey != null;
}

class DataTableSort {
  const DataTableSort(this.key, this.ascending);
  final String key;
  final bool ascending;
}

/// The table view of a record list: a soft header band and rows.
///
/// Table only. Loading, empty, error, refreshing, pagination and the other
/// view modes belong to `AppDataView`, which wraps this widget.
///
/// Columns are hidden progressively by priority and by the width of the
/// container ([DataTableLayout]); the primary column never hides. The screen
/// type plays no part here, so the table can never disagree with the shell.
/// The supplied [rows] are only the current server page: nothing is sorted,
/// filtered or paginated locally.
class AppDataTable<T> extends StatelessWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.rowId,
    this.sortKey,
    this.sortAscending = true,
    this.onSort,
    this.selectedIds = const {},
    this.selectionListenable,
    this.readSelectedIds,
    this.highlightedRowId,
    this.pinFirstColumn = false,
    this.onSelectionChanged,
    this.showSelection,
    this.selectionEnabled = true,
    this.rowActionsBuilder,
    this.expansion,
    this.onRowActivated,
    this.onRowTap,
    this.onRowLongPress,
    this.onRowDoubleTap,
    this.density,
    this.zebra = DataTableStyle.defaultZebra,
  });

  /// The columns that fit [width] once the selection and action tracks are
  /// reserved. `AppDataView` uses it to decide when a table is too narrow.
  static List<DataTableColumn<T>> visibleFor<T>(
    BuildContext context,
    List<DataTableColumn<T>> columns, {
    required double width,
    required bool hasSelection,
    required bool hasActions,
  }) {
    final hit = context.ui.size.width(AppComponentSize.hitArea);
    final reserved =
        (hasSelection ? hit : 0) + (hasActions ? hit * _actionTrackHits : 0);
    return DataTableLayout.visibleColumns(
      columns,
      availableWidth: width - reserved,
      minWidth: context.ui.size.width(AppComponentSize.tableColumnMin),
      primaryMinWidth: context.ui.size.width(
        AppComponentSize.tableColumnPrimaryMin,
      ),
    );
  }

  /// Two inline actions plus the overflow menu, with room to spare.
  static const _actionTrackHits = 4;

  final List<DataTableColumn<T>> columns;
  final List<T> rows;
  final Object Function(T row) rowId;
  final String? sortKey;
  final bool sortAscending;
  final ValueChanged<DataTableSort>? onSort;
  final Set<Object> selectedIds;
  final Listenable? selectionListenable;
  final Set<Object> Function()? readSelectedIds;
  final Object? Function()? highlightedRowId;
  final bool pinFirstColumn;

  Set<Object> get _selection => readSelectedIds?.call() ?? selectedIds;
  final ValueChanged<Set<Object>>? onSelectionChanged;

  /// Keeps the selection track in the layout even when the current tab is read-only.
  final bool? showSelection;
  final bool selectionEnabled;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final DataRowExpansion<T>? expansion;
  final ValueChanged<T>? onRowActivated;

  /// Row activation that takes precedence over selection when supplied.
  /// Checkboxes remain the explicit selection affordance.
  final ValueChanged<T>? onRowTap;
  final ValueChanged<T>? onRowLongPress;
  final ValueChanged<T>? onRowDoubleTap;
  final AppDensity? density;
  final bool zebra;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Inside a page scroll the height is unbounded: natural height.
        final bounded = constraints.hasBoundedHeight;
        final effectiveDensity = density ?? AppDensity.comfortable;
        if (pinFirstColumn && columns.isNotEmpty) {
          return AppDensityScope(
            density: effectiveDensity,
            child: _pinnedTable(
              context,
              DataTableStyle(context, density: effectiveDensity, zebra: zebra),
              constraints.maxWidth,
            ),
          );
        }
        final visible = visibleFor(
          context,
          columns,
          width: constraints.maxWidth,
          hasSelection: showSelection ?? onSelectionChanged != null,
          hasActions: rowActionsBuilder != null,
        );
        return AppDensityScope(
          density: effectiveDensity,
          child: _table(
            context,
            DataTableStyle(context, density: effectiveDensity, zebra: zebra),
            visible,
            bounded,
          ),
        );
      },
    );
  }
}
