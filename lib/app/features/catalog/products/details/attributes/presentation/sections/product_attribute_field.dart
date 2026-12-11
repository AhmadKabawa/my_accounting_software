import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/attribute_value_models.dart';

class ProductAttributeField extends StatelessWidget {
  const ProductAttributeField({
    super.key,
    required this.section,
    required this.definition,
    required this.controller,
    required this.focusNode,
    required this.readOnly,
  });

  final ProductAttributesSection section;
  final AttributeDefinition definition;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool readOnly;

  String get _label => definition.unitLabel == null || definition.unitLabel!.isEmpty
      ? definition.name
      : '${definition.name} (${definition.unitLabel})';

  @override
  Widget build(BuildContext context) {
    final enabled = !readOnly;
    switch (definition.dataType) {
      case 'boolean':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(_label, type: AppTextType.labelMedium),
            AppSwitch(
              value: section.values[definition.id] == true,
              semanticsKey: ProductAttributesKeys.attributesTitle,
              onChanged: enabled
                  ? (value) => section.update(definition.id, value)
                  : null,
            ),
          ],
        );
      case 'option':
        final options =
            section.options[definition.optionSetId] ??
            const <AttributeOption>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            CatalogEntityPickerCubitField<int>(
              key: ValueKey('attribute-option-set-${definition.optionSetId}'),
              options: [
                for (final option in options)
                  AppEntityOption<int>(
                    value: option.id,
                    label: option.name,
                  ),
              ],
              selected: section.values[definition.id] is int
                  ? [section.values[definition.id] as int]
                  : const <int>[],
              enabled: enabled,
              readOnly: readOnly,
              clearable: !definition.isRequired,
              onChanged: (values) => section.update(
                definition.id,
                values.isEmpty ? null : values.first,
              ),
            ),
          ],
        );
      case 'date':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            AppDatePickerField(
              label: _AttributeLabel(_label),
              value: DateOnly.fromApiString(
                section.values[definition.id]?.toString(),
              ),
              enabled: enabled,
              clearable: !definition.isRequired,
              onChanged: (value) => section.update(
                definition.id,
                value == null ? null : DateOnly.toApiString(value),
              ),
            );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            AppTextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              readOnly: readOnly,
              labelKey: ProductAttributesKeys.attributesTitle,
              hideLabel: true,
              keyboardType: definition.dataType == 'number'
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : definition.dataType == 'date'
                  ? TextInputType.datetime
                  : TextInputType.text,
              inputFormatters: definition.dataType == 'number'
                  ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))]
                  : null,
              maxLines: definition.dataType == 'json'
                  ? 8
                  : definition.dataType == 'text'
                  ? 3
                  : 1,
              onChanged: (value) {
                if (value.isEmpty) {
                  section.update(definition.id, null);
                  return;
                }
                if (definition.dataType == 'json') {
                  try {
                    section.update(definition.id, jsonDecode(value));
                  } on FormatException {
                    section.update(definition.id, value);
                  }
                  return;
                }
                section.update(definition.id, value);
              },
            ),
          ],
        );
    }
  }
}


class _AttributeLabel implements AppKey {
  const _AttributeLabel(this.value);

  final String value;

  @override
  String get key => value;

  @override
  String get ar => value;

  @override
  String get en => value;
}
