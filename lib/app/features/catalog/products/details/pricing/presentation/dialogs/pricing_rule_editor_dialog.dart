import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_code_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rule_editor_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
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
            onGlobalChanged: (value) => setDialogState(() => globalRule = value),
            targetType: targetType,
            onTargetTypeChanged: (value) {
              final oldPicker = targetPicker;
              targetType = value;
              targetPicker = _createTargetPicker(value);
              if (targetPicker != null) unawaited(targetPicker!.load());
              if (oldPicker != null) unawaited(oldPicker.close());
              fields['targetIds'].clear();
              fields['targetNames'].clear();
              setDialogState(() {});
            },
            targetPicker: targetPicker,
            targetSpec: _targetLookupSpec(targetType),
            methodByList: methodByList,
            costBasisByList: costBasisByList,
            setDialogState: setDialogState,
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
  return sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(spec.kind));
}

LookupFieldSpec? _targetLookupSpec(String targetType) => switch (targetType) {
  'product_type' => LookupFieldSpecs.productType,
  'category' => LookupFieldSpecs.category,
  'brand' => LookupFieldSpecs.brand,
  'tag' => LookupFieldSpecs.tags,
  _ => null,
};
