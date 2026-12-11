import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Flat server-searched category results with multiple selections and one
/// primary item. Full parent paths are supplied by the owning page.
@Deprecated('Use the catalog category tree picker flow.')
class CategorySelectionPicker extends StatefulWidget {
  const CategorySelectionPicker({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    required this.primaryId,
    required this.onPrimaryChanged,
    required this.onQueryChanged,
    this.categoryPaths = const {},
    this.selectedItems = const [],
    this.addAction,
    this.enabled = true,
  });

  final List<CatalogLookup> options;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;
  final int? primaryId;
  final ValueChanged<int?> onPrimaryChanged;
  final ValueChanged<String> onQueryChanged;
  final Map<int, String> categoryPaths;
  final List<CatalogLookup> selectedItems;
  final Widget? addAction;
  final bool enabled;

  @override
  State<CategorySelectionPicker> createState() =>
      _CategorySelectionPickerState();
}

class _CategorySelectionPickerState extends State<CategorySelectionPicker> {
  late final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allOptions = <int, CatalogLookup>{
      for (final item in widget.options) item.id: item,
      for (final item in widget.selectedItems) item.id: item,
    };
    final selectedOptions = allOptions.values
        .where((item) => widget.selectedIds.contains(item.id))
        .toList(growable: false);
    CatalogLookup? primary;
    for (final item in selectedOptions) {
      if (item.id == widget.primaryId) {
        primary = item;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          controller: _searchController,
          labelKey: PickersKeys.search,
          enabled: widget.enabled,
          onChanged: widget.onQueryChanged,
        ),
        if (widget.addAction != null) widget.addAction!,
        AppChipSelect<int>(
          options: allOptions.values
              .map(
                (item) => AppChipOption<int>(
                  value: item.id,
                  label: widget.categoryPaths[item.id] ?? item.name,
                ),
              )
              .toList(),
          selected: widget.selectedIds,
          onChanged: widget.onChanged,
          enabled: widget.enabled,
        ),
        SearchableDropdown<CatalogLookup>(
          options: selectedOptions,
          labelKey: PickersKeys.primaryCategory,
          optionLabel: (item) => item.name,
          optionSubtitle: (item) => widget.categoryPaths[item.id],
          value: primary,
          onChanged: (item) => widget.onPrimaryChanged(item?.id),
          enabled: widget.enabled && selectedOptions.isNotEmpty,
          filterLocally: true,
          clearable: true,
        ),
      ],
    );
  }
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
