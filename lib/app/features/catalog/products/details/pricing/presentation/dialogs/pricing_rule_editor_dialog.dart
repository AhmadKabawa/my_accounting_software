import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_code_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rule_editor_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';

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
  final initialTargetTypes = rule == null || rule.targets.isEmpty
      ? <String>['product']
      : rule.targets.map((target) => target.targetType).toSet().toList();
  final initialValues = <String, String>{
    'name': duplicate ? '${rule?.name ?? ''}${PricingRulesKeys.copySuffix.tr(context: context)}' : rule?.name ?? '',
    'code': duplicate ? '' : rule?.code ?? '',
    'priority': (rule?.priority ?? 0).toString(),
    'notes': rule?.notes ?? '',
    for (final type in const ['product', 'product_type', 'category', 'brand', 'tag'])
      'targetIds_$type': '',
    for (final type in const ['product', 'product_type', 'category', 'brand', 'tag'])
      'targetNames_$type': '',
  };
  for (final type in initialTargetTypes) {
    final targets = rule?.targets.where((target) => target.targetType == type).toList() ??
        (type == 'product' ? [PricingRuleTarget(targetType: type, targetId: productId, targetName: '')] : <PricingRuleTarget>[]);
    initialValues['targetIds_$type'] = targets.map((target) => target.targetId).join(',');
    initialValues['targetNames_$type'] = targets.map((target) => target.targetName).join(',');
  }
  for (final list in priceLists) {
    final line = rule?.lines.where((item) => item.priceListId == list.id).firstOrNull;
    initialValues['percentage_${list.id}'] = (line?.percentage ?? 30).toString();
    initialValues['rounding_${list.id}'] = line?.roundingIncrement?.toString() ?? '';
  }
  final fields = CrudEditorFields(initialValues: initialValues);
  final initialCodeWasManual = !duplicate && (rule?.code.trim().isNotEmpty ?? false);
  var codeWasManuallyEdited = initialCodeWasManual;
  var updatingGeneratedCode = false;
  void syncGeneratedCode() {
    if (codeWasManuallyEdited) return;
    updatingGeneratedCode = true;
    final generated = pricingRuleCodeFromName(fields['name'].text);
    if (fields['code'].text != generated) fields['code'].text = generated;
    updatingGeneratedCode = false;
  }
  void trackManualCodeEdit() {
    if (!updatingGeneratedCode) codeWasManuallyEdited = true;
  }
  fields['name'].addListener(syncGeneratedCode);
  fields['code'].addListener(trackManualCodeEdit);
  syncGeneratedCode();
  var forced = rule?.isForced ?? false;
  var validFrom = rule?.validFrom;
  var validTo = rule?.validTo;
  var status = duplicate ? 'draft' : rule?.status ?? 'draft';
  var globalRule = rule?.targets.isEmpty ?? false;
  var targetTypes = List<String>.of(initialTargetTypes);
  final targetPickers = <String, LookupPickerCubit>{};
  for (final type in targetTypes) {
    final picker = _createTargetPicker(type);
    if (picker != null) {
      targetPickers[type] = picker;
      unawaited(picker.load());
    }
  }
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

  await showAppFormDialog<void>(
    context,
    (dialogContext) => StatefulBuilder(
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
              codeWasManuallyEdited = initialCodeWasManual;
              syncGeneratedCode();
              targetTypes
                ..clear()
                ..addAll(initialTargetTypes);
              for (final picker in targetPickers.values) {
                unawaited(picker.close());
              }
              targetPickers.clear();
              for (final type in targetTypes) {
                final picker = _createTargetPicker(type);
                if (picker != null) {
                  targetPickers[type] = picker;
                  unawaited(picker.load());
                }
              }
              selectedLists
                ..clear()
                ..addAll(initialSelectedLists);
              methodByList
                ..clear()
                ..addAll(initialMethodByList);
              costBasisByList
                ..clear()
                ..addAll(initialCostBasisByList);
            });
          },
          extraDirty: forced != initialForced ||
              validFrom != initialValidFrom ||
              validTo != initialValidTo ||
              status != initialStatus ||
              globalRule != initialGlobalRule ||
              !methodByList.entries.every((entry) => initialMethodByList[entry.key] == entry.value) ||
              !costBasisByList.entries.every((entry) => initialCostBasisByList[entry.key] == entry.value) ||
              targetTypes.length != initialTargetTypes.length ||
              !targetTypes.toSet().containsAll(initialTargetTypes) ||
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
            final targets = globalRule
                ? const <PricingRuleTarget>[]
                : [
                    for (final type in targetTypes)
                      for (final (index, id) in fields['targetIds_$type'].text
                          .split(',')
                          .map((value) => int.tryParse(value.trim()))
                          .whereType<int>()
                          .where((id) => id > 0)
                          .toSet()
                          .indexed)
                        PricingRuleTarget(
                          targetType: type,
                          targetId: id,
                          targetName: (() {
                            final names = fields['targetNames_$type'].text
                                .split(',')
                                .map((value) => value.trim())
                                .toList();
                            return index < names.length && names[index].isNotEmpty
                                ? names[index]
                                : PricingRulesKeys.unknownTarget.tr(
                                    context: dialogContext,
                                    namedArgs: {'type': type, 'id': id.toString()},
                                  );
                          })(),
                        ),
                  ];
            await cubit.save(PricingRuleDraft(
              id: duplicate ? null : rule?.id,
              name: fields['name'].text,
              code: fields['code'].text.trim().isEmpty
                  ? pricingRuleCodeFromName(fields['name'].text)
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
          builder: (context, scope) => buildPricingRuleEditorForm(
            context: context,
            fields: fields,
            priceLists: priceLists,
            selectedLists: selectedLists,
            forced: forced,
            onForcedChanged: (value) => setDialogState(() => forced = value),
            status: status,
            onStatusChanged: (value) => setDialogState(() => status = value),
            validFrom: validFrom,
            onValidFromChanged: (value) => setDialogState(() => validFrom = value),
            validTo: validTo,
            onValidToChanged: (value) => setDialogState(() => validTo = value),
            globalRule: globalRule,
            onGlobalChanged: (value) async {
              if (value) {
                final confirmed = await showConfirmDialog(
                  context,
                  titleKey: PricingRulesKeys.globalConfirmTitle,
                  messageKey: PricingRulesKeys.globalConfirmMessage,
                  confirmLabelKey: PricingRulesKeys.confirm,
                );
                if (!confirmed || !context.mounted) return;
              }
              setDialogState(() => globalRule = value);
            },
            targetTypes: targetTypes,
            onTargetTypesChanged: (values) {
              setDialogState(() {
                for (final type in targetPickers.keys.toList()) {
                  if (!values.contains(type)) {
                    unawaited(targetPickers.remove(type)!.close());
                  }
                }
                for (final type in values) {
                  if (type != 'product' && !targetPickers.containsKey(type)) {
                    final picker = _createTargetPicker(type);
                    if (picker != null) {
                      targetPickers[type] = picker;
                      unawaited(picker.load());
                    }
                  }
                }
                targetTypes
                  ..clear()
                  ..addAll(values);
              });
            },
            targetPickers: targetPickers,
            targetSpecs: {
              for (final type in targetTypes)
                if (_targetLookupSpec(type) case final spec?) type: spec,
            },
            methodByList: methodByList,
            costBasisByList: costBasisByList,
            setDialogState: setDialogState,
          ),
        ),
      ),
    ),
  );
  fields['name'].removeListener(syncGeneratedCode);
  fields['code'].removeListener(trackManualCodeEdit);
  fields.dispose();
  for (final picker in targetPickers.values) {
    await picker.close();
  }
  await cubit.close();
}

LookupPickerCubit? _createTargetPicker(String targetType) {
  final spec = _targetLookupSpec(targetType);
  if (spec == null) return null;
  return sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(spec.kind));
}

LookupFieldSpec? _targetLookupSpec(String targetType) => switch (targetType) {
  'product_type' => LookupFieldSpecs.productType,
  'category' => LookupFieldSpecs.category,
  'brand' => LookupFieldSpecs.brand,
  'tag' => LookupFieldSpecs.tags,
  _ => null,
};
