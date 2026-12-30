import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_row_expansion.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/equal_height_row.dart';

/// Records as tiles in a responsive grid. Tiles in one grid row share the
/// height of the tallest one without intrinsic measurement.
class AppDataGrid<T> extends StatelessWidget {
  const AppDataGrid({
    super.key,
    required this.rows,
    required this.rowId,
    required this.gridItemBuilder,
    this.gridColumns,
    this.selectedIds = const {},
    this.onSelectionChanged,
    this.rowActionsBuilder,
    this.expansion,
    this.onRowActivated,
    this.onRowTap,
  });

  /// Optional pane-aware column count. Automatic tile sizing remains the default.
  final int Function(BuildContext, double width)? gridColumns;
  final List<T> rows;
  final Object Function(T row) rowId;
  final Widget Function(BuildContext context, T row) gridItemBuilder;
  final Set<Object> selectedIds;
  final ValueChanged<Set<Object>>? onSelectionChanged;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final DataRowExpansion<T>? expansion;
  final ValueChanged<T>? onRowActivated;
  final ValueChanged<T>? onRowTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = context.ui.spacing.md;
        final minTileWidth = context.ui.size.width(
          AppComponentSize.gridTileWidth,
        );
        final suggested = gridColumns?.call(context, constraints.maxWidth);
        final columns = suggested != null && suggested > 0
            ? suggested
            : math
            .max(
              1,
              ((constraints.maxWidth + gap) / (minTileWidth + gap)).floor(),
            )
            .toInt();
        final rowCount = (rows.length + columns - 1) ~/ columns;
        return ListView.separated(
          shrinkWrap: !constraints.hasBoundedHeight,
          physics: constraints.hasBoundedHeight
              ? null
              : const NeverScrollableScrollPhysics(),
          itemCount: rowCount,
          separatorBuilder: (_, _) => SizedBox(height: gap),
          itemBuilder: (context, rowIndex) {
            final start = rowIndex * columns;
            final end = math.min(start + columns, rows.length).toInt();
            return EqualHeightRow(
              gap: gap,
              children: [
                for (var index = start; index < end; index++)
                  _tile(context, rows[index]),
                for (var empty = end; empty < start + columns; empty++)
                  const SizedBox.shrink(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _tile(BuildContext context, T row) {
    final id = rowId(row);
    final selected = selectedIds.contains(id);
    final hitArea = context.ui.size.height(AppComponentSize.hitArea);
    final hasHeader = onSelectionChanged != null || rowActionsBuilder != null;
    final parent = AppCard(
      padding: AppSpacing.sm,
      selected: selected,
      onTap: onRowTap != null
          ? () => onRowTap!(row)
          : onSelectionChanged != null
          ? () {
              final next = Set<Object>.from(selectedIds);
              selected ? next.remove(id) : next.add(id);
              onSelectionChanged!(next);
            }
          : onRowActivated == null
          ? null
          : () => onRowActivated!(row),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasHeader)
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: hitArea),
              child: Row(
                children: [
                  if (onSelectionChanged != null)
                    Checkbox(
                      value: selected,
                      onChanged: (checked) {
                        final next = Set<Object>.from(selectedIds);
                        (checked ?? false) ? next.add(id) : next.remove(id);
                        onSelectionChanged!(next);
                      },
                    ),
                  if (rowActionsBuilder != null)
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: rowActionsBuilder!(context, row),
                      ),
                    )
                  else
                    const Spacer(),
                ],
              ),
            ),
          gridItemBuilder(context, row),
        ],
      ),
    );
    final rowExpansion = expansion;
    if (rowExpansion == null) return parent;
    return KeyedSubtree(
      key: ValueKey(id),
      child: rowExpansion.wrap(context, id, row, parent),
    );
  }
}
