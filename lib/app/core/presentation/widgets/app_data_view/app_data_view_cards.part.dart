part of 'app_data_view.dart';

extension _RecordCards<T> on AppDataView<T> {
  Widget _cards(BuildContext context, bool bounded) {
    final gap = context.ui.spacing.md;
    return ListView.separated(
      shrinkWrap: !bounded,
      physics: bounded ? null : const NeverScrollableScrollPhysics(),
      itemCount: rows.length,
      separatorBuilder: (_, _) => SizedBox(height: gap),
      itemBuilder: (context, index) {
        final row = rows[index];
        final id = rowId(row);
        final selected = selectedIds.contains(id);
        final parent = GestureDetector(
          onLongPress: onRowLongPress == null
              ? null
              : () => onRowLongPress!(row),
          onDoubleTap: onRowDoubleTap == null
              ? null
              : () => onRowDoubleTap!(row),
          child: AppRecordCard<T>(
            row: row,
            columns: columns,
            cardBuilder: cardBuilder,
            selected: selectedIds.contains(id),
            onSelectionChanged: onSelectionChanged == null
                ? null
                : (checked) {
                    final next = Set<Object>.from(selectedIds);
                    checked ? next.add(id) : next.remove(id);
                    onSelectionChanged!(next);
                  },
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
            actions: rowActionsBuilder?.call(context, row),
          ),
        );
        final rowExpansion = expansion;
        if (rowExpansion == null) return parent;
        return KeyedSubtree(
          key: ValueKey(id),
          child: rowExpansion.wrap(context, id, row, parent),
        );
      },
    );
  }

  Widget _defaultEmpty(BuildContext context) => AppEmptyState(
    icon: AppIcons.info,
    titleKey: CatalogUiKeys.emptyTitle,
    descriptionKey: CatalogUiKeys.emptyDescription,
    compact: !ScreenEngine.isMobile(context),
  );
}
