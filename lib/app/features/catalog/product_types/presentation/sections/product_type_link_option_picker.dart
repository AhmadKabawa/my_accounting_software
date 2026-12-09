import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';

/// Shared AppEntityPicker adapter for existing catalog entities linked to a
/// product type. Creation remains owned by each catalog feature's manage flow.
class ProductTypeLinkOptionPicker extends StatelessWidget {
  const ProductTypeLinkOptionPicker({
    super.key,
    required this.options,
    required this.label,
    required this.enabled,
    required this.onSelected,
  });

  final List<ProductTypeLinkOption> options;
  final AppKey label;
  final bool enabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => CatalogEntityPickerField<int>(
    options: [
      for (final item in options)
        AppEntityOption<int>(
          value: item.id,
          label: item.name,
          code: item.code,
          subtitle: item.detail,
          isActive: item.isActive,
          data: item,
        ),
    ],
    label: label.tr(context: context),
    selected: const [],
    clearable: false,
    enabled: enabled,
    sorts: [
      AppEntitySort<int>(
        id: 'name',
        label: ProductTypesKeys.sortByName.tr(context: context),
        compare: (a, b) => a.label.compareTo(b.label),
      ),
      AppEntitySort<int>(
        id: 'code',
        label: ProductTypesKeys.codeLabel.tr(context: context),
        compare: (a, b) => (a.code ?? '').compareTo(b.code ?? ''),
      ),
    ],
    onChanged: (ids) {
      if (ids.isNotEmpty) onSelected(ids.first);
    },
  );
}
