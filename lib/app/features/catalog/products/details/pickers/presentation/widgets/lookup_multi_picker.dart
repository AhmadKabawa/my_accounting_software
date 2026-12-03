import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class LookupMultiPicker extends StatelessWidget {
  const LookupMultiPicker({
    super.key,
    required this.options,
    required this.selectedIds,
    required this.onChanged,
    this.enabled = true,
    this.addAction,
  });

  final List<CatalogLookup> options;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onChanged;
  final bool enabled;
  final Widget? addAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppChipSelect<int>(
        options: options
            .map(
              (item) => AppChipOption<int>(
                value: item.id,
                label: item.name,
              ),
            )
            .toList(),
        selected: selectedIds,
        onChanged: onChanged,
        enabled: enabled,
        searchable: true,
      ),
      if (addAction != null) addAction!,
    ],
  );
}
