part of 'data_table.dart';

extension _AppDataTableCells<T> on AppDataTable<T> {
  Widget _table(
    BuildContext context,
    DataTableStyle style,
    List<DataTableColumn<T>> visible,
    bool bounded,
  ) {
    final hit = context.ui.size.width(AppComponentSize.hitArea);

    Widget cells(T? row, {required bool header}) => Row(
      children: [
        if (showSelection ?? onSelectionChanged != null)
          _selectionCell(hit, row, header: header),
        for (final column in visible)
          Expanded(
            flex: column.flex,
            child: _dataCell(context, style, column, row, header: header),
          ),
        if (rowActionsBuilder != null)
          _actionCell(context, hit, row, header: header),
      ],
    );

    final headerBand = Container(
      constraints: BoxConstraints(minHeight: style.headerHeight),
      decoration: BoxDecoration(
        color: style.headerBackground,
        borderRadius: style.bandRadius,
      ),
      child: cells(null, header: true),
    );

    return Column(
      mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerBand,
        context.ui.spacing.gap(AppSpacing.xs),
        if (bounded)
          Expanded(
            child: ListView.builder(
              itemCount: rows.length,
              itemBuilder: (context, index) =>
                  _observedRow(context, style, rows[index], index, cells),
            ),
          )
        else
          for (final (index, row) in rows.indexed)
            _observedRow(context, style, row, index, cells),
      ],
    );
  }

  Widget _selectionCell(double hit, T? row, {required bool header}) => SizedBox(
    width: hit,
    child: header
        ? _observe<bool?>(
            () => _pageSelectionValue,
            (value) => Checkbox(
              tristate: true,
              value: value,
              onChanged: selectionEnabled && onSelectionChanged != null
                  ? (_) => _toggleAll(_pageSelectionValue != true)
                  : null,
            ),
          )
        : Checkbox(
            value: _selection.contains(rowId(row as T)),
            onChanged: selectionEnabled && onSelectionChanged != null
                ? (value) => _toggle(row, value ?? false)
                : null,
          ),
  );

  Widget _dataCell(
    BuildContext context,
    DataTableStyle style,
    DataTableColumn<T> column,
    T? row, {
    required bool header,
  }) => Padding(
    padding: style.cellPadding,
    child: header
        ? _header(column, style)
        : Align(
            alignment: column.numeric
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: column.cellBuilder(context, row as T),
          ),
  );

  Widget _actionCell(
    BuildContext context,
    double hit,
    T? row, {
    required bool header,
  }) => SizedBox(
    width: hit * AppDataTable._actionTrackHits,
    child: header
        ? const SizedBox.shrink()
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: rowActionsBuilder!(context, row as T),
          ),
  );

  Widget _observe<V>(V Function() read, Widget Function(V value) builder) {
    final listenable = selectionListenable;
    return listenable == null
        ? builder(read())
        : _ObservedTableValue(
            listenable: listenable,
            read: read,
            builder: builder,
          );
  }

  Widget _observedRow(
    BuildContext context,
    DataTableStyle style,
    T row,
    int index,
    Widget Function(T? row, {required bool header}) cells,
  ) {
    final id = rowId(row);
    final parent = _observe(
      () => (_selection.contains(id), highlightedRowId?.call() == id),
      (state) => _row(
        context,
        style,
        row,
        index,
        cells,
        selected: state.$1,
        highlighted: state.$2,
      ),
    );
    return KeyedSubtree(
      key: ValueKey(id),
      child: expansion?.wrap(context, id, row, parent) ?? parent,
    );
  }

  Widget _header(DataTableColumn<T> column, DataTableStyle style) {
    final sorted = column.sortable && sortKey == column.sortKey;
    return Semantics(
      button: column.sortable,
      child: InkWell(
        onTap: column.sortable && onSort != null
            ? () => onSort!(
                DataTableSort(
                  column.sortKey!,
                  sortKey == column.sortKey ? !sortAscending : true,
                ),
              )
            : null,
        child: Row(
          children: [
            Flexible(
              child: column.labelText == null
                  ? AppText(
                      column.labelKey,
                      type: AppTextType.tableHeader,
                      color: style.headerForeground,
                      maxLines: 2,
                    )
                  : AppText.raw(
                      column.labelText!,
                      type: AppTextType.tableHeader,
                      color: style.headerForeground,
                      maxLines: 2,
                    ),
            ),
            // Every sortable column shows an arrow: the active one points the
            // way it sorts, the others show the neutral "sortable" mark.
            if (column.loading)
              SizedBox.square(
                dimension: AppIconSize.sm.of(style.context),
                child: CircularProgressIndicator(
                  strokeWidth: AppBorderWidth.thin.of(style.context),
                  color: style.headerForeground,
                ),
              ),
            if (column.sortable)
              AppIcon(
                !sorted
                    ? AppIcons.sortNeutral
                    : sortAscending
                    ? AppIcons.sortAscending
                    : AppIcons.sortDescending,
                size: AppIconSize.sm,
                color: sorted
                    ? style.headerForeground
                    : style.headerForeground.withValues(alpha: 0.5),
              ),
          ],
        ),
      ),
    );
  }
}
