import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'sales_units_column_set.dart';
import 'sales_units_row_key.dart';
import 'sales_units_query.dart';
import 'sales_units_table_controller.dart';

/// One table renderer for all Sales Units tabs. Selection is supplied by
/// AppDataView; the identity column is always the first, primary column.
class SalesUnitsTable<T> extends StatelessWidget {
  const SalesUnitsTable({
    super.key,
    required this.columnSet,
    required this.rows,
    required this.rowKeyFor,
    required this.controller,
    this.loading = false,
    this.viewMode,
    this.gridItemBuilder,
    this.onRowTap,
    this.rowActionsBuilder,
    this.selectionEnabled = true,
    this.onSelectionChanged,
    this.tab = SalesUnitsTab.variants,
  });

  final SalesUnitsColumnSet<T> columnSet;
  final List<T> rows;
  final SalesUnitsRowKey Function(T row) rowKeyFor;
  final SalesUnitsTableController controller;
  final bool loading;
  final AppViewMode? viewMode;
  final Widget Function(BuildContext context, T row)? gridItemBuilder;
  final ValueChanged<T>? onRowTap;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final bool selectionEnabled;
  final ValueChanged<Set<Object>>? onSelectionChanged;
  final SalesUnitsTab tab;

  List<DataTableColumn<T>> get _columns => [
        for (final column in columnSet.allColumns)
          DataTableColumn<T>(
            labelKey: column.titleKey,
            labelText: column.titleText,
            sortKey: column.sortKey,
            priority: column.id == 'identity'
                ? DataTableColumnPriority.primary
                : DataTableColumnPriority.secondary,
            flex: column.width.round().clamp(1, 12).toInt(),
            cellBuilder: (context, row) => column.buildCell(
              context,
              row,
              editing: controller.viewController.state.activeVariantKey ==
                  rowKeyFor(row).value,
            ),
          ),
      ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller.viewController,
        builder: (context, _) {
          if (loading && rows.isEmpty) {
            return SingleChildScrollView(
              key: PageStorageKey<String>('cat02.salesUnits.${tab.name}.sharedTable'),
              controller: controller.scrollControllerFor(tab),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDataTable<T>(
                    columns: _columns,
                    rows: const [],
                    rowId: (row) => rowKeyFor(row).value,
                    showSelection: true,
                    selectionEnabled: selectionEnabled,
                    onSelectionChanged: selectionEnabled
                        ? (ids) {
                            controller.updateSelection(ids);
                            onSelectionChanged?.call(ids);
                          }
                        : null,
                    selectedIds: controller.selectedRowKeys.cast<Object>(),
                  ),
                  for (var index = 0; index < 5; index++)
                    AppSkeleton.tableRow(columns: _columns.length + 1),
                ],
              ),
            );
          }
          final requestedMode = viewMode ??
              controller.viewController.state.viewMode ??
              AppViewMode.table;
          final safeMode = requestedMode == AppViewMode.grid &&
                  gridItemBuilder == null
              ? AppViewMode.table
              : requestedMode;
          return SingleChildScrollView(
            key: PageStorageKey<String>('cat02.salesUnits.${tab.name}.sharedTable'),
            controller: controller.scrollControllerFor(tab),
            child: AppDataView<T>(
              columns: _columns,
              rows: rows,
              rowId: (row) => rowKeyFor(row).value,
              mode: safeMode,
              refreshing: loading,
              gridItemBuilder: gridItemBuilder,
              selectedIds: controller.selectedRowKeys.cast<Object>(),
              showSelection: true,
              selectionEnabled: selectionEnabled,
              onSelectionChanged: selectionEnabled
                  ? (ids) {
                      controller.updateSelection(ids);
                      onSelectionChanged?.call(ids);
                    }
                  : null,
              onRowTap: onRowTap,
              rowActionsBuilder: rowActionsBuilder,
            ),
          );
        },
      );
}
