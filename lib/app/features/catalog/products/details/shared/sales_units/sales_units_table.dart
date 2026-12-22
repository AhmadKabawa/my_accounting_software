import 'sales_units_column_widths.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'sales_units_column_set.dart';
import 'sales_units_row_key.dart';
import 'sales_units_query.dart';
import 'sales_units_table_controller.dart';
import 'sales_units_shell_keys.dart';
import 'sales_units_table_frame.dart';

/// Shared sales-units table with a fixed identity column and batches of rows.
class SalesUnitsTable<T> extends StatefulWidget {
  const SalesUnitsTable({
    super.key,
    required this.columnSet,
    required this.rows,
    required this.rowKeyFor,
    required this.controller,
    this.loading = false,
    this.emptyState,
    this.errorState,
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
  final ValueChanged<T>? onRowTap;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final bool selectionEnabled;
  final ValueChanged<Set<Object>>? onSelectionChanged;
  final SalesUnitsTab tab;

  @override
  State<SalesUnitsTable<T>> createState() => _SalesUnitsTableState<T>();
}

class _SalesUnitsTableState<T> extends State<SalesUnitsTable<T>> {
  static const _batchSize = 50;
  int _limit = _batchSize;
  late SalesUnitsQuery _query;
  late bool _selectionMode;
  late List<T> _batch;

  @override
  void initState() {
    super.initState();
    _listen();
    _updateRows();
  }

  void _listen() {
    final view = widget.controller.viewController;
    _query = view.queryFor(widget.tab);
    _selectionMode = view.state.selectionMode;
    view.addListener(_onViewChanged);
  }

  @override
  void didUpdateWidget(covariant SalesUnitsTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.viewController.removeListener(_onViewChanged);
      _listen();
    }
    if (oldWidget.tab != widget.tab ||
        oldWidget.controller != widget.controller) {
      _query = widget.controller.viewController.queryFor(widget.tab);
      _limit = _batchSize;
    }
    if (!identical(oldWidget.rows, widget.rows) ||
        oldWidget.tab != widget.tab ||
        oldWidget.controller != widget.controller) {
      _updateRows();
    }
  }

  void _onViewChanged() {
    final view = widget.controller.viewController;
    final state = view.state;
    final query = view.queryFor(widget.tab);
    if (_query == query && _selectionMode == state.selectionMode) return;
    setState(() {
      if (_query != query) {
        _query = query;
        _limit = _batchSize;
        _updateBatch();
      }
      _selectionMode = state.selectionMode;
    });
  }

  void _updateBatch() {
    _batch = widget.rows.take(_limit).toList(growable: false);
  }

  void _updateRows() {
    _updateBatch();
    final controller = widget.controller;
    final tab = widget.tab;
    final keys = widget.rows.map((row) => widget.rowKeyFor(row).value).toSet();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller == controller && widget.tab == tab) {
        controller.setVisibleRowKeys(tab, keys);
      }
    });
  }

  void _updateSelection(Set<Object> next) {
    widget.controller.updateSelection(next);
    widget.onSelectionChanged?.call(next);
  }

  void _enterSelectionWithRow(T row) {
    final rowKey = widget.rowKeyFor(row).value;
    final next = Set<Object>.of(widget.controller.selectedRowKeys);
    if (_selectionMode) {
      if (!next.add(rowKey)) next.remove(rowKey);
    } else {
      widget.controller.viewController.toggleSelectionMode();
      next.add(rowKey);
    }
    _updateSelection(next);
  }

  @override
  void dispose() {
    widget.controller.viewController.removeListener(_onViewChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selecting = widget.selectionEnabled && _selectionMode;
    final view = widget.controller.viewController;
    final columns = [
      for (final column in widget.columnSet.allColumns)
        DataTableColumn<T>(
          labelKey: column.titleKey,
          labelText: column.titleText,
          sortKey: column.sortKey,
          priority: column.priority,
          pinnedWidth: context.ui.size.width(
            SalesUnitsColumnWidths.tokenFor(column.width),
          ),
          cellBuilder: (context, row) => column.buildCell(
            context,
            row,
            editing: view.state.activeVariantKey == widget.rowKeyFor(row).value,
          ),
        ),
    ];
    return SalesUnitsTableFrame(
      children: [
        AppDataTable<T>(
          columns: columns,
          rows: _batch,
          rowId: (row) => widget.rowKeyFor(row).value,
          showSelection: widget.selectionEnabled,
          selectionEnabled: selecting,
          onSelectionChanged: selecting ? _updateSelection : null,
          selectionListenable: view,
          readSelectedIds: () => widget.controller.selectedRowKeys,
          highlightedRowId: () => widget.tab == SalesUnitsTab.barcode
              ? view.scannedRow ?? view.state.activeVariantKey
              : view.state.activeVariantKey,
          pinFirstColumn: true,
          onRowTap: selecting ? _enterSelectionWithRow : widget.onRowTap,
          onRowLongPress: widget.selectionEnabled
              ? _enterSelectionWithRow
              : null,
          onRowDoubleTap: widget.selectionEnabled && !selecting
              ? _enterSelectionWithRow
              : null,
          rowActionsBuilder:
              widget.rowActionsBuilder ?? (_, _) => const SizedBox.shrink(),
        ),
        if (_batch.isEmpty)
          if (widget.loading)
            for (var index = 0; index < 5; index++)
              AppSkeleton.tableRow(columns: columns.length + 2)
          else
            Padding(
              padding: context.ui.padding.all(AppSpacing.lg),
              child: Center(
                child:
                    widget.errorState ??
                    widget.emptyState ??
                    const AppText(SalesUnitsShellKeys.emptyRows),
              ),
            )
        else if (widget.loading)
          AppSkeleton.tableRow(columns: columns.length + 2)
        else if (widget.errorState case final error?)
          error,
        if (_batch.length < widget.rows.length)
          Align(
            alignment: AlignmentDirectional.center,
            child: AppButton(
              CatalogUiKeys.showMore,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: () => setState(() {
                _limit += _batchSize;
                _updateBatch();
              }),
            ),
          ),
      ],
    );
  }
}
