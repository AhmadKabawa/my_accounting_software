import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/attribute_lookup_choices.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/entity/catalog_attribute.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/cubit/attribute_lookups/attribute_lookups_state.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';

List<AppEntityOption<int>> _unitOptions(Iterable<AttributeUnitChoice> choices) => [
  for (final choice in choices)
    AppEntityOption<int>(
      value: choice.id,
      label: choice.name,
      subtitle: choice.symbol,
      isActive: choice.isActive,
    ),
];

List<AppEntityOption<int>> _optionSetOptions(
  Iterable<AttributeOptionSetChoice> choices,
) => [
  for (final choice in choices)
    AppEntityOption<int>(
      value: choice.id,
      label: choice.name,
      code: choice.code,
      isActive: choice.isActive,
    ),
];

class AttributeUnitPicker extends StatelessWidget {
  const AttributeUnitPicker({
    super.key,
    required this.attribute,
    required this.keepCurrentInactive,
    required this.selectedId,
    required this.state,
    required this.onChanged,
  });
  final CatalogAttribute? attribute;
  final bool keepCurrentInactive;
  final int? selectedId;
  final AttributeLookupsState state;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = [...state.units];
    if (keepCurrentInactive &&
        selectedId != null &&
        !options.any((v) => v.id == selectedId) &&
        attribute?.unitId == selectedId) {
      options.add(
        AttributeUnitChoice(
          id: attribute!.unitId!,
          name: attribute!.unitName ?? '',
          symbol: attribute!.unitSymbol ?? '',
          isActive: false,
        ),
      );
    }
    return CoreEntityPickerField<int>(
      options: _unitOptions(options),
      label: AttributesKeys.unit.tr(context: context),
      selected: selectedId == null ? const [] : [selectedId!],
      isLoading: state.loading,
      errorText: state.unitFailure?.messageKey.tr(context: context),
      clearable: true,
      onChanged: (values) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            onChanged(values.isEmpty ? null : values.first);
          }
        });
      },
    );
  }
}

class AttributeOptionSetPicker extends StatelessWidget {
  const AttributeOptionSetPicker({
    super.key,
    required this.attribute,
    required this.keepCurrentInactive,
    required this.selectedId,
    required this.state,
    required this.locked,
    required this.onChanged,
  });
  final CatalogAttribute? attribute;
  final bool keepCurrentInactive;
  final int? selectedId;
  final AttributeLookupsState state;
  final bool locked;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = [...state.optionSets];
    if (keepCurrentInactive &&
        selectedId != null &&
        !options.any((v) => v.id == selectedId) &&
        attribute?.optionSetId == selectedId) {
      options.add(
        AttributeOptionSetChoice(
          id: attribute!.optionSetId!,
          name: attribute!.optionSetName ?? '',
          code: attribute!.optionSetCode ?? '',
          isActive: false,
        ),
      );
    }
    return FormField<int>(
      key: const ValueKey('attribute-option-set'),
      initialValue: selectedId,
      validator: (_) =>
          selectedId == null ||
              !options.any((option) => option.id == selectedId)
          ? AttributesKeys.required.tr(context: context)
          : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoreEntityPickerField<int>(
            options: _optionSetOptions(options),
            label: AttributesKeys.optionSet.tr(context: context),
            selected: selectedId == null ? const [] : [selectedId!],
            isLoading: state.loading,
            errorText: state.optionSetFailure?.messageKey.tr(
              context: context,
            ),
            clearable: true,
            enabled: !locked,
            onChanged: (values) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!field.mounted) return;
                onChanged(values.isEmpty ? null : values.first);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (field.mounted) field.validate();
                });
              });
            },
          ),
          if (field.hasError) AppText.raw(field.errorText!),
        ],
      ),
    );
  }
}
