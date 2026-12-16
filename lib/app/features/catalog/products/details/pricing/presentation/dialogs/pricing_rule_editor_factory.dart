import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule_code_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';

abstract final class PricingRuleEditorFactory {
  static List<String> targetTypesFor(PricingRule? rule) =>
      rule == null || rule.targets.isEmpty
      ? ['product']
      : rule.targets.map((target) => target.targetType).toSet().toList();

  static Map<String, String> initialValues({
    required BuildContext context,
    required PricingRule? rule,
    required bool duplicate,
    required int productId,
    required List<ProductPricingPriceList> priceLists,
    required List<String> targetTypes,
    bool applyToProduct = false,
  }) {
    final values = <String, String>{
      'name': duplicate
          ? '${rule?.name ?? ''}${PricingRulesKeys.copySuffix.tr(context: context)}'
          : rule?.name ?? '',
      'code': duplicate ? '' : rule?.code ?? '',
      'priority': (rule?.priority ?? 0).toString(),
      'notes': rule?.notes ?? '',
      for (final type in const ['product', 'product_type', 'category', 'brand', 'tag'])
        'targetIds_$type': '',
      for (final type in const ['product', 'product_type', 'category', 'brand', 'tag'])
        'targetNames_$type': '',
    };
    for (final type in targetTypes) {
      final targets = applyToProduct && type == 'product'
          ? [PricingRuleTarget(targetType: type, targetId: productId, targetName: '')]
          : rule?.targets.where((target) => target.targetType == type).toList() ??
              (type == 'product'
                  ? [PricingRuleTarget(targetType: type, targetId: productId, targetName: '')]
                  : <PricingRuleTarget>[]);
      values['targetIds_$type'] = targets.map((target) => target.targetId).join(',');
      values['targetNames_$type'] = targets.map((target) => target.targetName).join(',');
    }
    for (final list in priceLists) {
      final line = rule?.lines.where((item) => item.priceListId == list.id).firstOrNull;
      values['percentage_${list.id}'] = (line?.percentage ?? 30).toString();
      values['rounding_${list.id}'] = line?.roundingIncrement?.toString() ?? '';
    }
    return values;
  }

  static PricingRuleDraft buildDraft({
    required BuildContext context,
    required CrudEditorFields fields,
    required PricingRule? rule,
    required bool duplicate,
    required List<ProductPricingPriceList> priceLists,
    required List<String> targetTypes,
    required Set<int> selectedLists,
    required Map<int, String> methodByList,
    required Map<int, String> costBasisByList,
    required bool forced,
    required DateTime? validFrom,
    required DateTime? validTo,
    required String status,
    required bool globalRule,
  }) {
    final lines = [
      ...?rule?.lines.where(
        (line) => !priceLists.any((list) => list.id == line.priceListId),
      ),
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
                            context: context,
                            namedArgs: {'type': type, 'id': id.toString()},
                          );
                  })(),
                ),
          ];
    return PricingRuleDraft(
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
    );
  }
}
