import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

@Deprecated('Use LookupPickerField.')
class LookupMultiPicker extends StatelessWidget {
  const LookupMultiPicker({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
    this.addAction,
    this.selectedItems = const [],
    this.loading = false,
    this.errorKey,
    this.onQueryChanged,
    this.maxSelected,
  });

  final List<CatalogLookup> options;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;
  final bool enabled;
  final Widget? addAction;
  final List<CatalogLookup> selectedItems;
  final bool loading;
  final AppKey? errorKey;
  final ValueChanged<String>? onQueryChanged;
  final int? maxSelected;

  @override
  Widget build(BuildContext context) {
    final selected = <CatalogLookup>{
      ...selectedItems,
      ...options.where((item) => selectedIds.contains(item.id)),
    };
    return AppLookupPicker<CatalogLookup>(
      options: options,
      selectedItems: selected.toList(growable: false),
      selectedValues: selected,
      labelKey: PickersKeys.search,
      optionLabel: (item) => item.name,
      optionSubtitle: (item) => item.code,
      mode: AppLookupSelectionMode.multiple,
      onMultiChanged: (items) =>
          onChanged(items.map((item) => item.id).toSet()),
      onQueryChanged: onQueryChanged,
      filterLocally: false,
      loading: loading,
      errorKey: errorKey,
      enabled: enabled,
      maxSelected: maxSelected,
      onAddNew: addAction == null ? null : (_) => addAction!,
    );
  }
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
