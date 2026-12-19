part of 'data_table.dart';

extension _AppDataTableRow<T> on AppDataTable<T> {
  Widget _row(
    BuildContext context,
    DataTableStyle style,
    T row,
    int index,
    Widget Function(T? row, {required bool header}) cells, {
    required bool selected,
    required bool highlighted,
  }) {
    return Focus(
      canRequestFocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          node.nextFocus();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          node.previousFocus();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.enter) {
          if (onRowTap != null) {
            onRowTap!(row);
          } else if (selectionEnabled && onSelectionChanged != null) {
            _toggle(row, !selected);
          } else {
            onRowActivated?.call(row);
          }
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.space) {
          if (selectionEnabled && onSelectionChanged != null)
            _toggle(row, !selected);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        container: true,
        selected: selected,
        child: Material(
          color: style.rowColor(index, selected: selected || highlighted),
          borderRadius: style.bandRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            hoverColor: style.rowHover,
            onTap: onRowTap != null
                ? () => onRowTap!(row)
                : selectionEnabled && onSelectionChanged != null
                ? () => _toggle(row, !selected)
                : onRowActivated == null
                ? null
                : () => onRowActivated!(row),
            onLongPress: onRowLongPress == null
                ? null
                : () => onRowLongPress!(row),
            onDoubleTap: onRowDoubleTap == null
                ? null
                : () => onRowDoubleTap!(row),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: style.rowHeight),
              child: Theme(
                data: Theme.of(context).copyWith(
                  textTheme: Theme.of(context).textTheme.apply(
                    bodyColor: selected || highlighted
                        ? style.selectedRowForeground
                        : style.colors.onSurface,
                    displayColor: selected || highlighted
                        ? style.selectedRowForeground
                        : style.colors.onSurface,
                  ),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    color: selected || highlighted
                        ? style.selectedRowForeground
                        : style.colors.onSurface,
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      color: selected || highlighted
                          ? style.selectedRowForeground
                          : style.colors.onSurface,
                    ),
                    child: cells(row, header: false),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool? get _pageSelectionValue {
    if (rows.isEmpty) return false;
    final selectedCount = rows
        .where((row) => _selection.contains(rowId(row)))
        .length;
    if (selectedCount == 0) return false;
    if (selectedCount == rows.length) return true;
    return null;
  }

  void _toggle(T row, bool selected) {
    final callback = onSelectionChanged;
    if (!selectionEnabled || callback == null) return;
    final next = Set<Object>.from(_selection);
    selected ? next.add(rowId(row)) : next.remove(rowId(row));
    callback(next);
  }

  void _toggleAll(bool selected) {
    final callback = onSelectionChanged;
    if (!selectionEnabled || callback == null) return;
    final next = Set<Object>.from(_selection);
    for (final row in rows) {
      selected ? next.add(rowId(row)) : next.remove(rowId(row));
    }
    callback(next);
  }
}
