import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rule_editor_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';

Future<void> showPricingRuleEditor(
  BuildContext context, {
  required List<ProductPricingPriceList> priceLists,
  required int productId,
  PricingRule? rule,
}) async {
  if (rule?.isSystem == true) return;
  final cubit = sl<PricingRuleEditorCubit>();
  final fields = CrudEditorFields(initialValues: {
    'name': rule?.name ?? '',
    'code': rule?.code ?? '',
    'priority': (rule?.priority ?? 0).toString(),
    'percentage': (rule?.lines.firstOrNull?.percentage ?? 30).toString(),
    'notes': rule?.notes ?? '',
  });
  var forced = rule?.isForced ?? false;
  var validFrom = rule?.validFrom;
  var validTo = rule?.validTo;
  var status = rule?.status ?? 'draft';
  var globalRule = rule?.targets.isEmpty ?? false;
  final selectedLists = <int>{
    ...?rule?.lines.map((line) => line.priceListId),
    if (rule == null && priceLists.isNotEmpty) priceLists.first.id,
  };
  final selectedTargetIds = <int>{
    ...?rule?.targets.where((target) => target.targetType == 'product').map((target) => target.targetId),
    if (rule == null) productId,
  };
  final selectedTargetNames = <int, String>{
    for (final target in rule?.targets ?? const <PricingRuleTarget>[])
      if (target.targetType == 'product') target.targetId: target.targetName,
    if (rule == null) productId: 'Product #$productId',
  };

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => BlocProvider.value(
        value: cubit,
        child: CrudEditorDialog<PricingRuleEditorCubit, PricingRuleEditorState, CrudEditorOutcome>(
          cubit: cubit,
          fields: fields,
          mode: rule == null ? CrudEditorMode.add : CrudEditorMode.edit,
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
          onSave: () async {
            final lines = [
              for (final list in priceLists.where((item) => selectedLists.contains(item.id)))
                PricingRuleLine(
                  priceListId: list.id,
                  priceListName: list.name,
                  calculationMethod: 'markup',
                  percentage: num.tryParse(fields['percentage'].text.trim()) ?? -1,
                  costBasis: 'last_purchase',
                ),
            ];
            final targets = globalRule
                ? const <PricingRuleTarget>[]
                : [
                    for (final id in selectedTargetIds)
                      PricingRuleTarget(
                        targetType: 'product',
                        targetId: id,
                        targetName: selectedTargetNames[id] ?? 'Product #$id',
                      ),
                  ];
            await cubit.save(PricingRuleDraft(
              id: rule?.id,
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
              AppTextField(controller: fields['percentage'], labelKey: PricingRulesKeys.percent),
              AppTextField(controller: fields['notes'], labelKey: PricingRulesKeys.notes, maxLines: 2),
              AppDatePickerField(
                label: PricingRulesKeys.validity,
                value: validFrom,
                onChanged: (value) => setDialogState(() => validFrom = value),
                clearable: true,
              ),
              AppDatePickerField(
                label: PricingRulesKeys.validity,
                value: validTo,
                firstDate: validFrom,
                onChanged: (value) => setDialogState(() => validTo = value),
                clearable: true,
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
  await cubit.close();
}
