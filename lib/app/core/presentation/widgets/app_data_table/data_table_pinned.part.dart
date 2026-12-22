part of 'data_table.dart';

extension _PinnedDataTable<T> on AppDataTable<T> {
  Widget _pinnedTable(
    BuildContext context,
    DataTableStyle style,
    double width,
  ) {
    final hit = context.ui.size.width(AppComponentSize.hitArea);
    final identityWidth =
        columns.first.pinnedWidth ??
        context.ui.size.width(AppComponentSize.tableColumnPrimaryMin);
    final minColumn = context.ui.size.width(AppComponentSize.tableColumnMin);
    final selectionWidth = showSelection ?? onSelectionChanged != null
        ? hit
        : 0.0;
    final actionsWidth = rowActionsBuilder == null
        ? 0.0
        : hit * AppDataTable._actionTrackHits;
    final leadingWidth = identityWidth + selectionWidth;
    final visible = columns.skip(1).toList();
    double minimumWidth() =>
        leadingWidth +
        actionsWidth +
        visible.fold<double>(
          0,
          (sum, column) => sum + (column.pinnedWidth ?? minColumn),
        );
    if (context.ui.screen.isMobile && minimumWidth() > width) {
      visible.removeWhere(
        (column) => column.priority == DataTableColumnPriority.hiddenOnMobile,
      );
    }
    final contentWidth = minimumWidth() > width ? minimumWidth() : width;

    Widget table(BuildContext scrollContext) {
      final position = Scrollable.maybeOf(
        scrollContext,
        axis: Axis.horizontal,
      )?.position;
      final direction = Directionality.of(scrollContext);
      Widget cells(T? row, {required bool header, int index = 0}) {
        final id = row == null ? null : rowId(row);
        final active =
            id != null &&
            (_selection.contains(id) || highlightedRowId?.call() == id);
        final color = header
            ? style.headerBackground
            : style.rowColor(index, selected: active);
        final leading = SizedBox(
          width: leadingWidth,
          child: ColoredBox(
            color: Color.alphaBlend(color, style.surface),
            child: Row(
              children: [
                if (selectionWidth > 0)
                  _selectionCell(hit, row, header: header),
                SizedBox(
                  width: identityWidth,
                  child: _dataCell(
                    scrollContext,
                    style,
                    columns.first,
                    row,
                    header: header,
                  ),
                ),
              ],
            ),
          ),
        );
        return Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            Row(
              children: [
                SizedBox(width: leadingWidth),
                for (final column in visible)
                  if (column.pinnedWidth case final fixedWidth?)
                    SizedBox(
                      width: fixedWidth,
                      child: _dataCell(
                        scrollContext,
                        style,
                        column,
                        row,
                        header: header,
                      ),
                    )
                  else
                    Expanded(
                      flex: column.flex,
                      child: _dataCell(
                        scrollContext,
                        style,
                        column,
                        row,
                        header: header,
                      ),
                    ),
                if (rowActionsBuilder != null)
                  _actionCell(scrollContext, hit, row, header: header),
              ],
            ),
            if (position == null)
              leading
            else
              AnimatedBuilder(
                animation: position,
                child: leading,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    position.pixels * (direction == TextDirection.ltr ? 1 : -1),
                    0,
                  ),
                  child: child,
                ),
              ),
          ],
        );
      }

      return SizedBox(
        width: contentWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: style.headerBackground,
                borderRadius: style.bandRadius,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: style.headerHeight),
                child: cells(null, header: true),
              ),
            ),
            context.ui.spacing.gap(AppSpacing.xs),
            for (final (index, row) in rows.indexed)
              _observedRow(
                scrollContext,
                style,
                row,
                index,
                (row, {required header}) =>
                    cells(row, header: header, index: index),
              ),
          ],
        ),
      );
    }

    return contentWidth > width
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Builder(builder: table),
          )
        : table(context);
  }
}
