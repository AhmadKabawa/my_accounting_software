import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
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
  Widget build(BuildContext context) => AppEntityPicker<int>(
    options: [
      for (final group in groups)
        AppEntityOption<int>(
          value: group.id,
          label: group.name,
          code: group.code,
          isActive: group.isActive,
          subtitle: group.code,
        ),
    ],
    selectionMode: AppEntitySelectionMode.single,
    label: ProductSizesKeys.addGroup.tr(context: context),
    hint: ProductSizesKeys.addGroup.tr(context: context),
    enabled: !readOnly && groups.isNotEmpty,
    clearable: false,
    filters: [
      AppEntityFilter<int>(
        id: 'size_group_code',
        label: ProductSizesKeys.codeFilter.tr(context: context),
        values: [
          AppEntityFilterValue<int>(
            id: 'with_code',
            label: ProductSizesKeys.withCode.tr(context: context),
            matches: (option) => option.code?.trim().isNotEmpty ?? false,
          ),
          AppEntityFilterValue<int>(
            id: 'without_code',
            label: ProductSizesKeys.withoutCode.tr(context: context),
            matches: (option) => option.code?.trim().isNotEmpty != true,
          ),
        ],
      ),
      AppEntityFilter<int>(
        id: 'size_group_status',
        label: ProductSizesKeys.statusFilter.tr(context: context),
        values: [
          AppEntityFilterValue<int>(
            id: 'active',
            label: ProductSizesKeys.active.tr(context: context),
            matches: (option) => option.isActive,
          ),
          AppEntityFilterValue<int>(
            id: 'inactive',
            label: ProductSizesKeys.inactive.tr(context: context),
            matches: (option) => !option.isActive,
          ),
        ],
      ),
    ],
    sorts: [
      AppEntitySort<int>(
        id: 'size_group_name',
        label: ProductSizesKeys.sortName.tr(context: context),
        compare: (a, b) =>
            a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      ),
      AppEntitySort<int>(
        id: 'size_group_code',
        label: ProductSizesKeys.sortCode.tr(context: context),
        compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
          (b.code ?? '').toLowerCase(),
        ),
      ),
    ],
    onChanged: (values) {
      if (values.isEmpty) return;
      for (final group in groups) {
        if (group.id == values.first) {
          onSelected(group);
          return;
        }
      }
    },
  );
}
