import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Flat, paged category selector. The owning Cubit supplies the current parent
/// page; this widget deliberately does not build a local category tree.
class CategorySelectionPicker extends StatelessWidget {
  const CategorySelectionPicker({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
  });

  final List<CatalogLookup> options;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => AppChipSelect<int>(
    options: options.map((item) => AppChipOption<int>(value: item.id, label: item.name)).toList(),
    selected: selectedIds,
    onChanged: onChanged,
    enabled: enabled,
    searchable: true,
  );
}
