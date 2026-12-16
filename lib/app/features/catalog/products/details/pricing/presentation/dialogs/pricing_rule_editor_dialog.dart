import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_code_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_factory.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_target_picker_factory.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rule_editor_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_form.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';

Future<void> showPricingRuleEditor(
  BuildContext context, {
  required List<ProductPricingPriceList> priceLists,
  required int productId,
  PricingRule? rule,
  bool duplicate = false,
  bool applyToProduct = false,
  bool completeMissing = false,
}) async {
  if (rule?.isSystem == true && !duplicate) return;
  final cubit = sl<PricingRuleEditorCubit>();
  final rulesCubit = context.read<PricingRulesCubit>();
  final initialTargetTypes = applyToProduct
      ? <String>['product']
      : PricingRuleEditorFactory.targetTypesFor(rule);
  final initialValues = PricingRuleEditorFactory.initialValues(
    context: context,
    rule: rule,
    duplicate: duplicate,
    productId: productId,
    priceLists: priceLists,
    targetTypes: initialTargetTypes,
    applyToProduct: applyToProduct,
  );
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
  var globalRule = applyToProduct ? false : rule?.targets.isEmpty ?? false;
  var targetTypes = List<String>.of(initialTargetTypes);
  final targetPickers = <String, LookupPickerCubit>{};
  PricingRuleTargetPickerFactory.sync(
    targetTypes,
    targetPickers,
    selectedIdsByType: _selectedTargetIdsByType(fields, targetTypes),
  );
  final selectedLists = <int>{
    ...?rule?.lines.map((line) => line.priceListId),
    if (completeMissing) ...priceLists.map((list) => list.id),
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
              PricingRuleTargetPickerFactory.sync(
                targetTypes,
                targetPickers,
                selectedIdsByType: _selectedTargetIdsByType(fields, targetTypes),
              );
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
            await cubit.save(PricingRuleEditorFactory.buildDraft(
              context: dialogContext,
              fields: fields,
              rule: rule,
              duplicate: duplicate,
              priceLists: priceLists,
              targetTypes: targetTypes,
              selectedLists: selectedLists,
              methodByList: methodByList,
              costBasisByList: costBasisByList,
              forced: forced,
              validFrom: validFrom,
              validTo: validTo,
              status: status,
              globalRule: globalRule,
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
                targetTypes
                  ..clear()
                  ..addAll(values);
                PricingRuleTargetPickerFactory.sync(
                  targetTypes,
                  targetPickers,
                  selectedIdsByType: _selectedTargetIdsByType(fields, targetTypes),
                );
              });
            },
            targetPickers: targetPickers,
            targetSpecs: {
              for (final type in targetTypes)
                if (PricingRuleTargetPickerFactory.lookupSpec(type) case final spec?) type: spec,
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


Map<String, Set<int>> _selectedTargetIdsByType(
  CrudEditorFields fields,
  List<String> targetTypes,
) => {
  for (final type in targetTypes)
    type: fields['targetIds_$type'].text
        .split(',')
        .map((value) => int.tryParse(value.trim()))
        .whereType<int>()
        .where((id) => id > 0)
        .toSet(),
};
