import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

/// Lightweight client-side CRUD projection for the already-linked rows on a
/// product-type details page. The detail endpoint currently loads each link
/// collection as a whole, so search/sort/page operate on that complete set.
class ProductTypeLinkDataTable<T> extends StatefulWidget {
  const ProductTypeLinkDataTable({
    super.key,
    required this.rows,
    required this.columns,
    required this.rowId,
    required this.searchText,
    required this.compareRows,
    required this.onRemove,
    required this.onRemoveSelected,
    required this.rowActionsBuilder,
    required this.canManage,
    this.pageSize = 8,
  });

  final List<T> rows;
  final List<DataTableColumn<T>> columns;
  final Object Function(T row) rowId;
  final String Function(T row) searchText;
  final int Function(T a, T b, String sortKey) compareRows;
  final Future<void> Function(T row) onRemove;
  final Future<void> Function(List<T> rows) onRemoveSelected;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final bool canManage;
  final int pageSize;

  @override
  State<ProductTypeLinkDataTable<T>> createState() =>
      _ProductTypeLinkDataTableState<T>();
}

class _ProductTypeLinkDataTableState<T>
    extends State<ProductTypeLinkDataTable<T>> {
  final _searchController = TextEditingController();
  final Set<Object> _selectedIds = {};
  String? _sortKey;
  bool _ascending = true;
  int _page = 1;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ProductTypeLinkDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final validIds = widget.rows.map(widget.rowId).toSet();
    _selectedIds.removeWhere((id) => !validIds.contains(id));
    final pageCount = _pageCount(_filteredRows.length);
    if (_page > pageCount) _page = pageCount;
  }

  List<T> get _filteredRows {
    final term = _searchController.text.trim().toLowerCase();
    final result = widget.rows
        .where((row) => term.isEmpty ||
            widget.searchText(row).toLowerCase().contains(term))
        .toList();
    final key = _sortKey;
    if (key != null) {
      result.sort((a, b) {
        final value = widget.compareRows(a, b, key);
        return _ascending ? value : -value;
      });
    }
    return result;
  }

  int _pageCount(int count) =>
      count == 0 ? 1 : (count / widget.pageSize).ceil();

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRows;
    final pages = _pageCount(filtered.length);
    final start = (_page - 1) * widget.pageSize;
    final visibleRows = filtered.skip(start).take(widget.pageSize).toList();
    final selectedRows = widget.rows
        .where((row) => _selectedIds.contains(widget.rowId(row)))
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 300,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() => _page = 1),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: ProductTypesKeys.searchLinkedItems.tr(
                    context: context,
                  ),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            if (widget.canManage && selectedRows.isNotEmpty)
              TextButton.icon(
                onPressed: () => _removeSelected(selectedRows),
                icon: const Icon(Icons.link_off_outlined),
                label: Text(ProductTypesKeys.removeSelectedLinks.tr(
                  context: context,
                  namedArgs: {'count': selectedRows.length.toString()},
                )),
              ),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppDataTable<T>(
          columns: widget.columns,
          rows: visibleRows,
          rowId: widget.rowId,
          sortKey: _sortKey,
          sortAscending: _ascending,
          onSort: (sort) => setState(() {
            _sortKey = sort.key;
            _ascending = sort.ascending;
            _page = 1;
          }),
          selectedIds: _selectedIds,
          onSelectionChanged: widget.canManage
              ? (ids) => setState(() {
                    _selectedIds
                      ..clear()
                      ..addAll(ids);
                  })
              : null,
          rowActionsBuilder: widget.rowActionsBuilder,
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              ProductTypesKeys.linkedPageIndicator.tr(
                context: context,
                namedArgs: {
                  'page': _page.toString(),
                  'pages': pages.toString(),
                  'count': filtered.length.toString(),
                },
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: ProductTypesKeys.previousPage.tr(context: context),
                  onPressed: _page > 1
                      ? () => setState(() => _page--)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: ProductTypesKeys.nextPage.tr(context: context),
                  onPressed: _page < pages
                      ? () => setState(() => _page++)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _removeSelected(List<T> rows) async {
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductTypesKeys.removeSelectedLinks,
      messageKey: ProductTypesKeys.removeSelectedLinksConfirmation,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: ProductTypesKeys.removeSelectedLinks,
    );
    if (!confirmed || !mounted) return;
    setState(_selectedIds.clear);
    await widget.onRemoveSelected(rows);
  }
}
