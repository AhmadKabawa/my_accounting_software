import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'product_type_link_section.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

/// Card projection with local multi-selection for bulk relationship removal.
class ProductTypeLinkCards<T> extends StatefulWidget {
  const ProductTypeLinkCards({
    super.key,
    required this.rows,
    required this.rowId,
    required this.itemBuilder,
    required this.searchText,
    this.onBulkRemove,
  });

  final List<T> rows;
  final Object Function(T row) rowId;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String Function(T item) searchText;
  final Future<void> Function(Set<Object> ids)? onBulkRemove;

  @override
  State<ProductTypeLinkCards<T>> createState() =>
      _ProductTypeLinkCardsState<T>();
}

class _ProductTypeLinkCardsState<T> extends State<ProductTypeLinkCards<T>> {
  final Set<Object> _selectedIds = {};

  @override
  void didUpdateWidget(covariant ProductTypeLinkCards<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final validIds = widget.rows.map(widget.rowId).toSet();
    _selectedIds.removeWhere((id) => !validIds.contains(id));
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
  }

  @override
  Widget build(BuildContext context) {
    final query = ProductTypeLinkSearch.queryOf(context) ?? '';
    final visible = widget.rows.where(
      (item) => widget.searchText(item).toLowerCase().contains(query),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.onBulkRemove != null && _selectedIds.isNotEmpty) ...[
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
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm),
        ],
        if (visible.isEmpty)
          const AppEmptyState(
            icon: AppIcons.search,
            titleKey: ProductTypesKeys.noMatchingLinks,
            descriptionKey: ProductTypesKeys.noResultsDescription,
            compact: true,
          ),
        for (final item in visible) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.onBulkRemove != null)
                Checkbox(
                  value: _selectedIds.contains(widget.rowId(item)),
                  onChanged: (value) => setState(() {
                    final id = widget.rowId(item);
                    if (value == true) {
                      _selectedIds.add(id);
                    } else {
                      _selectedIds.remove(id);
                    }
                  }),
                ),
              Expanded(child: widget.itemBuilder(context, item)),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm),
        ],
      ],
    );
  }
}
