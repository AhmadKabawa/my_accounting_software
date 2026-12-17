import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'sales_units_column_set.dart';
import 'sales_units_row_key.dart';
import 'sales_units_query.dart';
import 'sales_units_table_controller.dart';
import 'sales_units_shell_keys.dart';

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
    this.emptyState,
    this.errorState,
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
  final Widget? emptyState;
  final Widget? errorState;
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
                : column.priority,
            flex: column.width.round().clamp(1, 12).toInt(),
            loading: loading,
            cellBuilder: (context, row) => loading
                ? AppSkeleton.line(
                    width: context.ui.spacing.xxl,
                    height: context.ui.spacing.sm,
                    delay: Duration.zero,
                  )
                : column.buildCell(
              context,
              row,
              editing: controller.viewController.state.activeVariantKey ==
                  rowKeyFor(row).value,
            ),
          ),
      ];


  void _toggleRowSelection(T row) {
    final key = rowKeyFor(row).value;
    final next = Set<Object>.from(controller.selectedRowKeys);
    if (!next.add(key)) next.remove(key);
    controller.updateSelection(next);
    onSelectionChanged?.call(next);
  }

  void _enterSelectionWithRow(T row) {
    if (controller.viewController.state.selectionMode) {
      _toggleRowSelection(row);
      return;
    }
    controller.viewController.toggleSelectionMode();
    final next = Set<Object>.from(controller.selectedRowKeys)..add(rowKeyFor(row).value);
    controller.updateSelection(next);
    onSelectionChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final tableHeight = (MediaQuery.sizeOf(context).height * 0.45)
        .clamp(280.0, 560.0)
        .toDouble();
    return AnimatedBuilder(
      animation: controller.viewController,
      builder: (context, _) {
        final visibleKeys = rows.map((row) => rowKeyFor(row).value).toSet();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          controller.setVisibleRowKeys(tab, visibleKeys);
        });
        final selecting = selectionEnabled &&
            controller.viewController.state.selectionMode;
        if (loading && rows.isEmpty) {
          return SizedBox(
            key: const ValueKey('sales-units-table-viewport'),
            height: tableHeight,
            child: SingleChildScrollView(
              key: PageStorageKey<String>(
                'cat02.salesUnits.${tab.name}.sharedTable',
              ),
              controller: controller.scrollControllerFor(tab),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDataTable<T>(
                    columns: _columns,
                    rows: const [],
                    rowId: (row) => rowKeyFor(row).value,
                    showSelection: true,
                    selectionEnabled: selecting,
                    onSelectionChanged: selecting
                        ? (ids) {
                            controller.updateSelection(ids);
                            onSelectionChanged?.call(ids);
                          }
                        : null,
                    selectedIds: controller.selectedRowKeys.cast<Object>(),
                    rowActionsBuilder:
                        rowActionsBuilder ?? (_, _) => const SizedBox.shrink(),
                  ),
                  for (var index = 0; index < 5; index++)
                    AppSkeleton.tableRow(columns: _columns.length + 2),
                ],
              ),
            ),
          );
        }
        if (rows.isEmpty) {
          return SizedBox(
            key: const ValueKey('sales-units-table-viewport'),
            height: tableHeight,
            child: SingleChildScrollView(
              key: PageStorageKey<String>(
                'cat02.salesUnits.${tab.name}.sharedTable',
              ),
              controller: controller.scrollControllerFor(tab),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppDataTable<T>(
                    columns: _columns,
                    rows: const [],
                    rowId: (row) => rowKeyFor(row).value,
                    showSelection: true,
                    selectionEnabled: false,
                    selectedIds: controller.selectedRowKeys.cast<Object>(),
                    rowActionsBuilder:
                        rowActionsBuilder ?? (_, _) => const SizedBox.shrink(),
                  ),
                  SizedBox(
                    height: tableHeight * 0.45,
                    child: Center(
                      child: errorState ??
                          emptyState ??
                          const AppText(SalesUnitsShellKeys.emptyRows),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final displayColumns = MediaQuery.sizeOf(context).width < 600
            ? _columns.take(3).toList(growable: false)
            : _columns;
        return SizedBox(
          key: const ValueKey('sales-units-table-viewport'),
          height: tableHeight,
          child: SingleChildScrollView(
            key: PageStorageKey<String>(
              'cat02.salesUnits.${tab.name}.sharedTable',
            ),
            controller: controller.scrollControllerFor(tab),
            child: AppDataView<T>(
              columns: displayColumns,
              rows: rows,
              rowId: (row) => rowKeyFor(row).value,
              mode: AppViewMode.table,
              refreshing: loading,
              gridItemBuilder: gridItemBuilder,
              selectedIds: controller.selectedRowKeys.cast<Object>(),
              showSelection: true,
              selectionEnabled: selecting,
              onSelectionChanged: selecting
                  ? (ids) {
                      controller.updateSelection(ids);
                      onSelectionChanged?.call(ids);
                    }
                  : null,
              // Let AppDataTable own row selection while selection mode is
              // active. Outside selection mode, the same row tap opens details.
              onRowTap: selecting ? _toggleRowSelection : onRowTap,
              onRowLongPress:
                  selectionEnabled ? _enterSelectionWithRow : null,
              onRowDoubleTap:
                  selectionEnabled ? _enterSelectionWithRow : null,
              rowActionsBuilder:
                  rowActionsBuilder ?? (_, _) => const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }

}
