import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

Widget buildPricingRuleEditorForm({
  required BuildContext context,
  required CrudEditorFields fields,
  required List<ProductPricingPriceList> priceLists,
  required Set<int> selectedLists,
  required bool forced,
  required ValueChanged<bool> onForcedChanged,
  required String status,
  required ValueChanged<String> onStatusChanged,
  required DateTime? validFrom,
  required ValueChanged<DateTime?> onValidFromChanged,
  required DateTime? validTo,
  required ValueChanged<DateTime?> onValidToChanged,
  required bool globalRule,
  required ValueChanged<bool> onGlobalChanged,
  required List<String> targetTypes,
  required ValueChanged<List<String>> onTargetTypesChanged,
  required Map<String, LookupPickerCubit> targetPickers,
  required Map<String, LookupFieldSpec> targetSpecs,
  required Map<int, String> methodByList,
  required Map<int, String> costBasisByList,
  required StateSetter setDialogState,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    AppTextField(controller: fields['name'], labelKey: PricingRulesKeys.ruleName),
    AppTextField(controller: fields['code'], labelKey: PricingRulesKeys.code),
    AppSwitch(
      value: forced,
      labelKey: PricingRulesKeys.forced,
      onChanged: onForcedChanged,
    ),
    AppTextField(
      controller: fields['priority'],
      labelKey: PricingRulesKeys.priority,
      enabled: !forced,
      keyboardType: TextInputType.number,
    ),
    AppText(PricingRulesKeys.lists),
    SearchableDropdown<ProductPricingPriceList>(
      options: priceLists.where((list) => !selectedLists.contains(list.id)).toList(growable: false),
      labelKey: PricingRulesKeys.lists,
      optionLabel: (list) => '${list.name} · ${list.currencyCode}',
      value: null,
      clearable: false,
      showAllOption: false,
      mode: SearchableDropdownMode.panel,
      onChanged: (list) {
        if (list != null) setDialogState(() => selectedLists.add(list.id));
      },
    ),
    AppButton(
      PricingRulesKeys.allLists,
      variant: AppButtonVariant.text,
      onPressed: () => setDialogState(() {
        selectedLists
          ..clear()
          ..addAll(priceLists.map((list) => list.id));
      }),
    ),
    for (final list in priceLists.where((item) => selectedLists.contains(item.id))) ...[
      Row(
        children: [
          Expanded(child: AppText.raw(list.name, type: AppTextType.titleSmall)),
          AppButton(
            PricingRulesKeys.removeList,
            variant: AppButtonVariant.text,
            onPressed: () => setDialogState(() => selectedLists.remove(list.id)),
          ),
        ],
      ),
      AppTextField(
        controller: fields['percentage_${list.id}'],
        labelKey: PricingRulesKeys.percentage,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      AppChipSelect<String>(
        multiple: false,
        options: [
          AppChipOption(value: 'markup', label: PricingRulesKeys.methodMarkup.tr(context: context)),
          AppChipOption(value: 'margin', label: PricingRulesKeys.methodMargin.tr(context: context)),
        ],
        selected: {methodByList[list.id] ?? 'markup'},
        onChanged: (values) {
          if (values.isNotEmpty) setDialogState(() => methodByList[list.id] = values.first);
        },
      ),
      AppChipSelect<String>(
        multiple: false,
        options: [
          AppChipOption(value: 'last_purchase', label: PricingRulesKeys.costLast.tr(context: context)),
          AppChipOption(value: 'average', label: PricingRulesKeys.costAverage.tr(context: context)),
        ],
        selected: {costBasisByList[list.id] ?? 'last_purchase'},
        onChanged: (values) {
          if (values.isNotEmpty) setDialogState(() => costBasisByList[list.id] = values.first);
        },
      ),
      AppTextField(
        controller: fields['rounding_${list.id}'],
        labelKey: PricingRulesKeys.rounding,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
    ],
    AppTextField(controller: fields['notes'], labelKey: PricingRulesKeys.notes, maxLines: 2),
    AppChipSelect<String>(
      multiple: false,
      options: [
        AppChipOption(value: 'draft', label: PricingRulesKeys.draft.tr(context: context)),
        AppChipOption(value: 'active', label: PricingRulesKeys.active.tr(context: context)),
        AppChipOption(value: 'disabled', label: PricingRulesKeys.disabled.tr(context: context)),
      ],
      selected: {status},
      onChanged: (values) { if (values.isNotEmpty) onStatusChanged(values.first); },
    ),
    AppDatePickerField(
      label: PricingRulesKeys.validFrom,
      value: validFrom,
      onChanged: onValidFromChanged,
      clearable: true,
    ),
    AppDatePickerField(
      label: PricingRulesKeys.validTo,
      value: validTo,
      firstDate: validFrom,
      onChanged: onValidToChanged,
      clearable: true,
    ),
    for (final type in targetTypes) ...[
      Row(
        children: [
          Expanded(
            child: SearchableDropdown<String>(
              options: [
                for (final option in const ['product', 'product_type', 'category', 'brand', 'tag'])
                  if (option == type || !targetTypes.contains(option)) option,
              ],
              labelKey: PricingRulesKeys.targetType,
              optionLabel: (value) => switch (value) {
                'product' => PricingRulesKeys.productTarget.tr(context: context),
                'product_type' => PricingRulesKeys.productTypeTarget.tr(context: context),
                'category' => PricingRulesKeys.categoryTarget.tr(context: context),
                'brand' => PricingRulesKeys.brandTarget.tr(context: context),
                _ => PricingRulesKeys.tagTarget.tr(context: context),
              },
              value: type,
              clearable: false,
              showAllOption: false,
              mode: SearchableDropdownMode.panel,
              enabled: !globalRule,
              onChanged: (value) {
                if (value == null || value == type) return;
                final next = [...targetTypes];
                next[targetTypes.indexOf(type)] = value;
                onTargetTypesChanged(next);
              },
            ),
          ),
          AppButton(
            PricingRulesKeys.removeTarget,
            variant: AppButtonVariant.text,
            onPressed: globalRule
                ? null
                : () => onTargetTypesChanged(
                    targetTypes.where((item) => item != type).toList(),
                  ),
          ),
        ],
      ),
      if (type == 'product')
        AppTextField(
          controller: fields['targetIds_$type'],
          labelKey: PricingRulesKeys.targets,
          keyboardType: TextInputType.text,
          enabled: !globalRule,
        )
      else
        LookupPickerField(
          spec: targetSpecs[type]!.copyWith(selectionMode: LookupFieldSelectionMode.multi),
          cubit: targetPickers[type]!,
          value: fields['targetIds_$type'].text
              .split(',')
              .map((value) => int.tryParse(value.trim()))
              .whereType<int>()
              .toList(),
          readOnly: globalRule,
          enabled: !globalRule,
          fallbackNames: {
            for (final (index, id) in fields['targetIds_$type'].text
                .split(',')
                .map((value) => int.tryParse(value.trim()))
                .whereType<int>()
                .indexed)
              id: fields['targetNames_$type'].text.split(',').asMap()[index] ?? '',
          },
          onChanged: (ids) {
            fields['targetIds_$type'].text = ids.join(',');
            fields['targetNames_$type'].text = ids
                .map((id) => targetPickers[type]!.resolve(id)?.name ?? '')
                .join(',');
          },
        ),
      if (type == 'product')
        AppTextField(
          controller: fields['targetNames_$type'],
          labelKey: PricingRulesKeys.targetName,
          enabled: !globalRule,
        ),
    ],
    AppButton(
      PricingRulesKeys.addTarget,
      variant: AppButtonVariant.text,
      onPressed: globalRule || targetTypes.length == 5
          ? null
          : () {
              final next = const ['product', 'product_type', 'category', 'brand', 'tag']
                  .firstWhere((value) => !targetTypes.contains(value));
              onTargetTypesChanged([...targetTypes, next]);
            },
    ),
    AppSwitch(
      value: globalRule,
      labelKey: PricingRulesKeys.globalConfirm,
      onChanged: onGlobalChanged,
    ),
  ],
);
