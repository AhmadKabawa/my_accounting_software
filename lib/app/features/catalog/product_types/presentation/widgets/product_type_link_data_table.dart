import 'package:flutter/material.dart';
import 'product_type_link_section.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

/// Local, fully-loaded relationship table. Search, sort and pagination never
/// issue a remote request; selection is retained while moving between pages.
class ProductTypeLinkDataTable<T> extends StatefulWidget {
  const ProductTypeLinkDataTable({
    super.key,
    required this.rows,
    required this.columns,
    required this.rowId,
    required this.searchText,
    required this.compare,
    this.rowActionsBuilder,
    this.onBulkRemove,
    this.pageSize = 8,
  }) : assert(pageSize > 0);

  final List<T> rows;
  final List<DataTableColumn<T>> columns;
  final Object Function(T row) rowId;
  final String Function(T row) searchText;
  final int Function(T a, T b, String sortKey) compare;
  final Widget Function(BuildContext context, T row)? rowActionsBuilder;
  final Future<void> Function(Set<Object> ids)? onBulkRemove;
  final int pageSize;

  @override
  State<ProductTypeLinkDataTable<T>> createState() =>
      _ProductTypeLinkDataTableState<T>();
}

class _ProductTypeLinkDataTableState<T>
    extends State<ProductTypeLinkDataTable<T>> {
  late final TextEditingController _searchController;
  final Set<Object> _selectedIds = {};
  String? _sortKey;
  bool _ascending = true;
  int _page = 0;
  String? _toolbarQuery;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final query = ProductTypeLinkSearch.queryOf(context);
    if (_toolbarQuery != query) {
      _toolbarQuery = query;
      _page = 0;
    }
  }

  @override
  void didUpdateWidget(covariant ProductTypeLinkDataTable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final validIds = widget.rows.map(widget.rowId).toSet();
    _selectedIds.removeWhere((id) => !validIds.contains(id));
    if (oldWidget.rows.length != widget.rows.length) _page = 0;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<T> _filteredRows(String query) {
    final result = widget.rows.where((row) {
      return query.isEmpty ||
          widget.searchText(row).toLowerCase().contains(query);
    }).toList();
    final key = _sortKey;
    if (key != null) {
      result.sort((a, b) {
        final value = widget.compare(a, b, key);
        return _ascending ? value : -value;
      });
    }
    return result;
  }

  Future<void> _removeSelected() async {
    final remove = widget.onBulkRemove;
    if (remove == null || _selectedIds.isEmpty) return;
    final ids = Set<Object>.of(_selectedIds);
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductTypesKeys.bulkRemoveTitle,
      messageKey: ProductTypesKeys.bulkRemoveMessage,
      messageArgs: {'count': ids.length.toString()},
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: ProductTypesKeys.deleteSelectedLinks,
    );
    if (!confirmed || !mounted) return;
    await remove(ids);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final query = _toolbarQuery ?? _searchController.text.trim().toLowerCase();
    final filtered = _filteredRows(query);
    final pageCount = (filtered.length / widget.pageSize)
        .ceil()
        .clamp(1, 1 << 30)
        .toInt();
    final safePage = _page.clamp(0, pageCount - 1).toInt();
    final start = safePage * widget.pageSize;
    final pageRows = filtered.skip(start).take(widget.pageSize).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_toolbarQuery == null)
          AppTextField(
            controller: _searchController,
            labelKey: ProductTypesKeys.searchLinks,
            prefixIcon: AppIcons.search,
            suffix: _searchController.text.isEmpty
                ? null
                : AppIconButton(
                    AppIcons.close,
                    tooltipKey: ProductTypesKeys.clearSearch,
                    onPressed: () => setState(() {
                      _searchController.clear();
                      _page = 0;
                    }),
                  ),
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() => _page = 0),
          ),
        if (widget.onBulkRemove != null && _selectedIds.isNotEmpty) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: AppText.raw(
                  ProductTypesKeys.selectedCount.tr(
                    context: context,
                    namedArgs: {'count': _selectedIds.length.toString()},
                  ),
                ),
              ),
              AppButton(
                ProductTypesKeys.deleteSelectedLinks,
                onPressed: _removeSelected,
                variant: AppButtonVariant.danger,
                size: AppButtonSize.small,
                icon: AppIcons.delete,
              ),
            ],
          ),
        ],
        context.ui.spacing.gap(AppSpacing.sm),
        if (query.isNotEmpty && filtered.isEmpty)
          const AppEmptyState(
            icon: AppIcons.search,
            titleKey: ProductTypesKeys.noMatchingLinks,
            descriptionKey: ProductTypesKeys.noResultsDescription,
            compact: true,
          )
        else
          AppDataTable<T>(
            columns: widget.columns,
            rows: pageRows,
            rowId: widget.rowId,
            selectedIds: _selectedIds,
            onSelectionChanged: widget.onBulkRemove == null
                ? null
                : (ids) => setState(() {
                    final visibleIds = pageRows.map(widget.rowId).toSet();
                    _selectedIds.removeWhere(visibleIds.contains);
                    _selectedIds.addAll(ids);
                  }),
            sortKey: _sortKey,
            sortAscending: _ascending,
            onSort: (sort) => setState(() {
              if (_sortKey == sort.key) {
                _ascending = !_ascending;
              } else {
                _sortKey = sort.key;
                _ascending = true;
              }
              _page = 0;
            }),
            rowActionsBuilder: widget.rowActionsBuilder,
          ),
        if (pageCount > 1) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppIconButton(
                AppIcons.chevronStart,
                tooltipKey: ProductTypesKeys.previousPage,
                onPressed: safePage == 0 ? null : () => setState(() => _page--),
              ),
              AppText.raw(
                ProductTypesKeys.pageOf.tr(
                  context: context,
                  namedArgs: {
                    'page': (safePage + 1).toString(),
                    'pages': pageCount.toString(),
                  },
                ),
              ),
              AppIconButton(
                AppIcons.chevronEnd,
                tooltipKey: ProductTypesKeys.nextPage,
                onPressed: safePage + 1 >= pageCount
                    ? null
                    : () => setState(() => _page++),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
