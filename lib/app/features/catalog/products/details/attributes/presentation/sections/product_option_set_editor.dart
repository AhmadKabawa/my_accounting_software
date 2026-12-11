import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/attribute_value_models.dart';

class ProductOptionSetEditor extends StatelessWidget {
  const ProductOptionSetEditor({
    super.key,
    required this.definition,
    required this.selectedIds,
    required this.enabled,
    required this.onChanged,
  });

  final ProductOptionSetDefinition definition;
  final List<int> selectedIds;
  final bool enabled;
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = selectedIds.toSet();
    final options = definition.options
        .where((option) => option.isActive || selected.contains(option.id))
        .map(
          (option) => AppEntityOption<int>(
            value: option.id,
            label: option.name,
            isActive: option.isActive,
          ),
        )
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(
          definition.isRequired ? '${definition.name} *' : definition.name,
          type: AppTextType.labelMedium,
        ),
        context.ui.spacing.gap(AppSpacing.xs, axis: Axis.vertical),
        CatalogEntityPickerField<int>(
          options: options,
          selected: selectedIds,
          selectionMode: definition.selectionType == 'multiple'
              ? AppEntitySelectionMode.multi
              : AppEntitySelectionMode.single,
          enabled: enabled,
          readOnly: !enabled,
          clearable: !definition.isRequired,
          isRequired: definition.isRequired,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
