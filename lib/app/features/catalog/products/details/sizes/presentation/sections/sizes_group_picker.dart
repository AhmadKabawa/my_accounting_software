import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';

class SizesGroupPicker extends StatelessWidget {
  const SizesGroupPicker({
    super.key,
    required this.groups,
    required this.readOnly,
    required this.onSelected,
  });

  final List<ProductSizeGroup> groups;
  final bool readOnly;
  final ValueChanged<ProductSizeGroup> onSelected;

  @override
  Widget build(BuildContext context) => SearchableDropdown<ProductSizeGroup>(
    options: groups,
    labelKey: ProductSizesKeys.addGroup,
    optionLabel: (group) => group.name,
    optionSubtitle: (group) => group.code,
    value: null,
    onChanged: (group) {
      if (group != null) onSelected(group);
    },
    enabled: !readOnly && groups.isNotEmpty,
    clearable: false,
    mode: SearchableDropdownMode.panel,
    searchable: true,
    showAllOption: false,
  );
}
