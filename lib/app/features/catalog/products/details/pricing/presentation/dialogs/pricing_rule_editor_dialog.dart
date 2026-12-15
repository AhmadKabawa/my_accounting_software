import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rule_editor_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

Future<void> showPricingRuleEditor(
  BuildContext context, {
  required List<ProductPricingPriceList> priceLists,
  required int productId,
  PricingRule? rule,
  bool duplicate = false,
}) async {
  if (rule?.isSystem == true) return;
  final cubit = sl<PricingRuleEditorCubit>();
  final rulesCubit = context.read<PricingRulesCubit>();
  final initialTargetType = rule?.targets.firstOrNull?.targetType ?? 'product';
  final targetIds = rule?.targets
      .where((target) => target.targetType == initialTargetType)
      .map((target) => target.targetId)
      .toList() ?? [productId];
  final targetNames = rule?.targets
      .where((target) => target.targetType == initialTargetType)
      .map((target) => target.targetName)
      .toList() ?? [''];
  final initialValues = <String, String>{
    'name': duplicate ? '${rule?.name ?? ''}${PricingRulesKeys.copySuffix.tr(context: context)}' : rule?.name ?? '',
    'code': duplicate ? '' : rule?.code ?? '',
    'priority': (rule?.priority ?? 0).toString(),
    'notes': rule?.notes ?? '',
    'targetIds': targetIds.join(','),
    'targetNames': targetNames.join(','),
  };
  for (final list in priceLists) {
    final line = rule?.lines.where((item) => item.priceListId == list.id).firstOrNull;
    initialValues['percentage_${list.id}'] = (line?.percentage ?? 30).toString();
    initialValues['rounding_${list.id}'] = line?.roundingIncrement?.toString() ?? '';
  }
  final fields = CrudEditorFields(initialValues: initialValues);
  var forced = rule?.isForced ?? false;
  var validFrom = rule?.validFrom;
  var validTo = rule?.validTo;
  var status = duplicate ? 'draft' : rule?.status ?? 'draft';
  var globalRule = rule?.targets.isEmpty ?? false;
  var targetType = initialTargetType;
  LookupPickerCubit? targetPicker = _createTargetPicker(targetType);
  if (targetPicker != null) unawaited(targetPicker.load());
  final selectedLists = <int>{
    ...?rule?.lines.map((line) => line.priceListId),
    if (rule == null && priceLists.isNotEmpty) priceLists.first.id,
  };
  final initialForced = forced;
  final initialValidFrom = validFrom;
  final initialValidTo = validTo;
  final initialStatus = status;
  final initialGlobalRule = globalRule;
  final methodByList = <int, String>{
    for (final list in priceLists)
      list.id: rule?.lines.where((line) => line.priceListId == list.id).firstOrNull?.calculationMethod ?? 'markup',
  };
  final costBasisByList = <int, String>{
    for (final list in priceLists)
      list.id: rule?.lines.where((line) => line.priceListId == list.id).firstOrNull?.costBasis ?? 'last_purchase',
  };
  final initialMethodByList = Map<int, String>.of(methodByList);
  final initialCostBasisByList = Map<int, String>.of(costBasisByList);
  final initialSelectedLists = Set<int>.of(selectedLists);

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => BlocProvider.value(
        value: cubit,
        child: CrudEditorDialog<PricingRuleEditorCubit, PricingRuleEditorState, CrudEditorOutcome>(
          cubit: cubit,
          fields: fields,
          mode: duplicate ? CrudEditorMode.duplicate : rule == null ? CrudEditorMode.add : CrudEditorMode.edit,
          labels: const CrudEditorLabels(
            addTitle: PricingRulesKeys.add,
            editTitle: PricingRulesKeys.edit,
            duplicateTitle: PricingRulesKeys.duplicate,
            subtitle: PricingRulesKeys.title,
            save: PricingRulesKeys.save,
            cancel: PricingRulesKeys.cancel,
          ),
          isSaving: (state) => state.saving,
          outcome: (effect) => effect,
          onSuccess: (_) => rulesCubit.refresh(),
          onReset: () {
            setDialogState(() {
              forced = initialForced;
              validFrom = initialValidFrom;
              validTo = initialValidTo;
              status = initialStatus;
              globalRule = initialGlobalRule;
              targetType = initialTargetType;
              selectedLists
                ..clear()
                ..addAll(initialSelectedLists);
              methodByList
                ..clear()
                ..addAll(initialMethodByList);
              costBasisByList
                ..clear()
                ..addAll(initialCostBasisByList);
              final oldPicker = targetPicker;
              targetPicker = _createTargetPicker(initialTargetType);
              if (targetPicker != null) unawaited(targetPicker!.load());
              if (oldPicker != null) unawaited(oldPicker.close());
            });
          },
          extraDirty: forced != initialForced ||
              validFrom != initialValidFrom ||
              validTo != initialValidTo ||
              status != initialStatus ||
              globalRule != initialGlobalRule ||
              !methodByList.entries.every((entry) => initialMethodByList[entry.key] == entry.value) ||
              !costBasisByList.entries.every((entry) => initialCostBasisByList[entry.key] == entry.value) ||
              targetType != initialTargetType ||
              selectedLists.length != initialSelectedLists.length ||
              !selectedLists.containsAll(initialSelectedLists),
          onSave: () async {
            final lines = [
              ...?rule?.lines.where((line) => !priceLists.any((list) => list.id == line.priceListId)),
              for (final list in priceLists.where((item) => selectedLists.contains(item.id)))
                PricingRuleLine(
                  priceListId: list.id,
                  priceListName: list.name,
                  calculationMethod: methodByList[list.id] ?? 'markup',
                  percentage: num.tryParse(fields['percentage_${list.id}'].text.trim()) ?? -1,
                  costBasis: costBasisByList[list.id] ?? 'last_purchase',
                  roundingIncrement: num.tryParse(fields['rounding_${list.id}'].text.trim()),
                ),
            ];
            final ids = fields['targetIds'].text
                .split(',')
                .map((value) => int.tryParse(value.trim()))
                .whereType<int>()
                .where((id) => id > 0)
                .toSet();
            final names = fields['targetNames'].text.split(',').map((value) => value.trim()).toList();
            final targets = globalRule
                ? const <PricingRuleTarget>[]
                : [
                    ...?rule?.targets.where((target) => target.targetType != targetType),
                    for (final (index, id) in ids.indexed)
                      PricingRuleTarget(
                        targetType: targetType,
                        targetId: id,
                        targetName: index < names.length && names[index].isNotEmpty
                            ? names[index]
                            : PricingRulesKeys.unknownTarget.tr(
                                context: dialogContext,
                                namedArgs: {'type': targetType, 'id': id.toString()},
                              ),
                      ),
                  ];
            await cubit.save(PricingRuleDraft(
              id: duplicate ? null : rule?.id,
              name: fields['name'].text,
              code: fields['code'].text.trim().isEmpty
                  ? fields['name'].text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
                  : fields['code'].text,
              status: status,
              priority: int.tryParse(fields['priority'].text.trim()) ?? 0,
              isForced: forced,
              validFrom: validFrom,
              validTo: validTo,
              notes: fields['notes'].text,
              lines: lines,
              targets: targets,
              isGlobalConfirmed: globalRule,
            ));
          },
          builder: (context, scope) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(controller: fields['name'], labelKey: PricingRulesKeys.name),
              AppTextField(controller: fields['code'], labelKey: PricingRulesKeys.code),
              AppSwitch(
                value: forced,
                labelKey: PricingRulesKeys.forced,
                onChanged: (value) => setDialogState(() => forced = value),
              ),
              AppTextField(
                controller: fields['priority'],
                labelKey: PricingRulesKeys.priority,
                enabled: !forced,
                keyboardType: TextInputType.number,
              ),
              AppText(PricingRulesKeys.lists),
              AppChipSelect<int>(
                searchable: true,
                selected: selectedLists,
                options: [
                  for (final list in priceLists)
                    AppChipOption(value: list.id, label: '${list.name} · ${list.currencyCode}'),
                ],
                onChanged: (values) => setDialogState(() {
                  selectedLists
                    ..clear()
                    ..addAll(values);
                }),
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
                AppText.raw(list.name, type: AppTextType.titleSmall),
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
                onChanged: (values) { if (values.isNotEmpty) setDialogState(() => status = values.first); },
              ),
              AppDatePickerField(
                label: PricingRulesKeys.validFrom,
                value: validFrom,
                onChanged: (value) => setDialogState(() => validFrom = value),
                clearable: true,
              ),
              AppDatePickerField(
                label: PricingRulesKeys.validTo,
                value: validTo,
                firstDate: validFrom,
                onChanged: (value) => setDialogState(() => validTo = value),
                clearable: true,
              ),
              AppChipSelect<String>(
                multiple: false,
                options: [
                  AppChipOption(value: 'product', label: PricingRulesKeys.productTarget.tr(context: context)),
                  AppChipOption(value: 'product_type', label: PricingRulesKeys.productTypeTarget.tr(context: context)),
                  AppChipOption(value: 'category', label: PricingRulesKeys.categoryTarget.tr(context: context)),
                  AppChipOption(value: 'brand', label: PricingRulesKeys.brandTarget.tr(context: context)),
                  AppChipOption(value: 'tag', label: PricingRulesKeys.tagTarget.tr(context: context)),
                ],
                selected: {targetType},
                enabled: !globalRule,
                onChanged: (values) {
                  if (values.isEmpty) return;
                  final nextType = values.first;
                  if (nextType == targetType) return;
                  final oldPicker = targetPicker;
                  targetType = nextType;
                  targetPicker = _createTargetPicker(nextType);
                  if (targetPicker != null) unawaited(targetPicker!.load());
                  if (oldPicker != null) unawaited(oldPicker.close());
                  fields['targetIds'].clear();
                  fields['targetNames'].clear();
                  setDialogState(() {});
                },
              ),
              if (targetType == 'product' || targetPicker == null) ...[
                AppTextField(controller: fields['targetIds'], labelKey: PricingRulesKeys.targets, keyboardType: TextInputType.text, enabled: !globalRule),
                AppTextField(controller: fields['targetNames'], labelKey: PricingRulesKeys.targetName, enabled: !globalRule),
              ] else
                LookupPickerField(
                  spec: _targetLookupSpec(targetType)!.copyWith(
                    selectionMode: LookupFieldSelectionMode.multi,
                  ),
                  cubit: targetPicker!,
                  value: fields['targetIds'].text
                      .split(',')
                      .map((value) => int.tryParse(value.trim()))
                      .whereType<int>()
                      .toList(),
                  readOnly: globalRule,
                  enabled: !globalRule,
                  fallbackNames: {
                    for (final (index, id) in fields['targetIds'].text
                        .split(',')
                        .map((value) => int.tryParse(value.trim()))
                        .whereType<int>()
                        .indexed)
                      id: fields['targetNames'].text.split(',').asMap()[index] ?? '',
                  },
                  onChanged: (ids) {
                    fields['targetIds'].text = ids.join(',');
                    fields['targetNames'].text = ids
                        .map((id) => targetPicker!.resolve(id)?.name ?? '')
                        .join(',');
                  },
                ),
              AppSwitch(
                value: globalRule,
                labelKey: PricingRulesKeys.globalConfirm,
                onChanged: (value) => setDialogState(() => globalRule = value),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  fields.dispose();
  if (targetPicker != null) await targetPicker.close();
  await cubit.close();
}

LookupPickerCubit? _createTargetPicker(String targetType) {
  final spec = _targetLookupSpec(targetType);
  if (spec == null) return null;
  return sl<LookupPickerCubit>(
    param1: CatalogLookupPickerParams(spec.kind),
  );
}

LookupFieldSpec? _targetLookupSpec(String targetType) => switch (targetType) {
  'product_type' => LookupFieldSpecs.productType,
  'category' => LookupFieldSpecs.category,
  'brand' => LookupFieldSpecs.brand,
  'tag' => LookupFieldSpecs.tags,
  _ => null,
};
