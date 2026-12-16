import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';

enum _PricingRulePickerAction { apply, completeMissing, newRule }

class _PricingRulePickerResult {
  const _PricingRulePickerResult(this.action, {this.rule});
  final _PricingRulePickerAction action;
  final PricingRule? rule;
}

Future<void> showPricingRulePicker(
  BuildContext context, {
  required List<PricingRule> rules,
  required List<ProductPricingPriceList> priceLists,
  required int productId,
}) async {
  final search = TextEditingController();
  var selectedId = rules.isEmpty ? null : rules.first.id;
  final result = await showDialog<_PricingRulePickerResult>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final query = search.text.trim().toLowerCase();
        final visible = rules.where((rule) =>
          query.isEmpty ||
          rule.name.toLowerCase().contains(query) ||
          rule.code.toLowerCase().contains(query),
        ).toList(growable: false);
        final selected = rules.where((rule) => rule.id == selectedId).firstOrNull;
        return AlertDialog(
          title: Text(PricingRulesKeys.add.tr(context: dialogContext)),
          content: SizedBox(
            width: dialogContext.ui.size.width(AppComponentSize.formDialogWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: search,
                  labelKey: PricingRulesKeys.searchRules,
                  prefixIcon: AppIcons.search,
                  onChanged: (_) => setDialogState(() {}),
                ),
                SizedBox(height: dialogContext.ui.spacing.md),
                SizedBox(
                  height: dialogContext.ui.spacing.xxl * 4,
                  child: visible.isEmpty
                      ? Center(child: Text(PricingRulesKeys.empty.tr(context: dialogContext)))
                      : ListView(
                          children: [
                            for (final rule in visible)
                              RadioListTile<int>(
                                value: rule.id,
                                groupValue: selectedId,
                                title: Text(rule.name),
                                subtitle: Text(rule.code),
                                onChanged: (value) => setDialogState(() => selectedId = value),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          actions: [
            AppButton(PricingRulesKeys.add, onPressed: () => Navigator.of(dialogContext).pop(
              const _PricingRulePickerResult(_PricingRulePickerAction.newRule),
            )),
            AppButton(PricingRulesKeys.completeMissing, onPressed: selected == null
              ? null
              : () => Navigator.of(dialogContext).pop(
                  _PricingRulePickerResult(
                    _PricingRulePickerAction.completeMissing,
                    rule: selected,
                  ),
                )),
            AppButton(PricingRulesKeys.apply, onPressed: selected == null
              ? null
              : () => Navigator.of(dialogContext).pop(
                  _PricingRulePickerResult(
                    _PricingRulePickerAction.apply,
                    rule: selected,
                  ),
                )),
          ],
        );
      },
    ),
  );
  search.dispose();
  if (result == null || !context.mounted) return;
  if (result.action == _PricingRulePickerAction.newRule) {
    await showPricingRuleEditor(
      context,
      priceLists: priceLists,
      productId: productId,
    );
    return;
  }
  final selectedRule = result.rule;
  if (selectedRule == null) return;
  // Applying an existing rule creates a product-scoped copy. This preserves
  // shared/system rules and lets the editor complete missing list/target data.
  await showPricingRuleEditor(
    context,
    priceLists: priceLists,
    productId: productId,
    rule: selectedRule,
    duplicate: true,
    applyToProduct: true,
    completeMissing: result.action == _PricingRulePickerAction.completeMissing,
  );
}
