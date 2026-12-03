import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Flat server-searched category results with multiple selections and one
/// primary item. Full parent paths are supplied by the owning page.
class CategorySelectionPicker extends StatelessWidget {
  const CategorySelectionPicker({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    required this.primaryId,
    required this.onPrimaryChanged,
    required this.onQueryChanged,
    this.categoryPaths = const {},
    this.enabled = true,
  });

  final List<CatalogLookup> options;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;
  final int? primaryId;
  final ValueChanged<int?> onPrimaryChanged;
  final ValueChanged<String> onQueryChanged;
  final Map<int, String> categoryPaths;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selectedOptions = options
        .where((item) => selectedIds.contains(item.id))
        .toList(growable: false);
    CatalogLookup? primary;
    for (final item in selectedOptions) {
      if (item.id == primaryId) {
        primary = item;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          labelKey: PickersKeys.search,
          enabled: enabled,
          onChanged: onQueryChanged,
        ),
        AppChipSelect<int>(
          options: options
              .map(
                (item) => AppChipOption<int>(
                  value: item.id,
                  label: categoryPaths[item.id] ?? item.name,
                ),
              )
              .toList(),
          selected: selectedIds,
          onChanged: onChanged,
          enabled: enabled,
        ),
        SearchableDropdown<CatalogLookup>(
          options: selectedOptions,
          labelKey: PickersKeys.primaryCategory,
          optionLabel: (item) => item.name,
          optionSubtitle: (item) => categoryPaths[item.id],
          value: primary,
          onChanged: (item) => onPrimaryChanged(item?.id),
          enabled: enabled && selectedOptions.isNotEmpty,
          filterLocally: true,
          clearable: true,
        ),
      ],
    );
  }
}
