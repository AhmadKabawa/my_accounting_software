import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_form_layout.dart';

class PricingRuleV2LineDraft {
  PricingRuleV2LineDraft({
    required this.included,
    required this.method,
    required String percentage,
    required this.basis,
    required String rounding,
    required this.active,
  }) : percentage = TextEditingController(text: percentage),
       rounding = TextEditingController(text: rounding);
  bool included;
  String method;
  final TextEditingController percentage;
  String basis;
  final TextEditingController rounding;
  bool active;
  void dispose() {
    percentage.dispose();
    rounding.dispose();
  }
}

class PricingRuleV2LinesSection extends StatelessWidget {
  const PricingRuleV2LinesSection({
    super.key,
    required this.priceLists,
    required this.lines,
    required this.isSystem,
    required this.readOnly,
    required this.onChanged,
  });
  final List<PricingRulePriceList> priceLists;
  final Map<int, PricingRuleV2LineDraft> lines;
  final bool isSystem;
  final bool readOnly;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      const AppText(PricingKeys.rulePriceLists, type: AppTextType.titleMedium),
      const AppText(
        PricingKeys.ruleDisplayCurrencyHint,
        type: AppTextType.bodySmall,
      ),
      if (!isSystem && !readOnly)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            PricingKeys.ruleSelectAllLists,
            variant: AppButtonVariant.outlined,
            onPressed: () {
              for (final line in lines.values) {
                line.included = true;
              }
              onChanged();
            },
          ),
        ),
      for (final list in priceLists) _priceLine(context, list),
    ],
  );

  Widget _priceLine(BuildContext context, PricingRulePriceList list) {
    final draft = lines[list.id]!;
    return AppCard(
      padding: AppSpacing.sm,
      selected: draft.included,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          CheckboxListTile(
            value: draft.included,
            onChanged: readOnly
                ? null
                : (value) {
                    draft.included = value ?? false;
                    onChanged();
                  },
            title: AppText.raw(list.name),
            subtitle: AppText.raw(
              '${list.code} · ${PricingKeys.ruleDisplayCurrency.tr(context: context)}: ${list.currencyCode ?? list.currencySymbol ?? ''}',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (draft.included) ...[
            AppChipSelect<String>(
              options: [
                AppChipOption(
                  value: 'markup',
                  label: PricingKeys.markup.tr(context: context),
                ),
                AppChipOption(
                  value: 'margin',
                  label: PricingKeys.margin.tr(context: context),
                ),
              ],
              selected: {draft.method},
              multiple: false,
              enabled: !readOnly,
              onChanged: (values) {
                draft.method = values.firstOrNull ?? 'markup';
                onChanged();
              },
            ),
            PricingFieldRow(
              first: AppTextField(
                controller: draft.percentage,
                labelKey: PricingKeys.percentage,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !readOnly,
              ),
              second: AppTextField(
                controller: draft.rounding,
                labelKey: PricingKeys.ruleRounding,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                enabled: !readOnly,
              ),
            ),
            AppChipSelect<String>(
              options: [
                AppChipOption(
                  value: 'last_purchase',
                  label: PricingKeys.lastPurchase.tr(context: context),
                ),
                AppChipOption(
                  value: 'average',
                  label: PricingKeys.average.tr(context: context),
                ),
              ],
              selected: {draft.basis},
              multiple: false,
              enabled: !readOnly,
              onChanged: (values) {
                draft.basis = values.firstOrNull ?? 'last_purchase';
                onChanged();
              },
            ),
            AppSwitch(
              value: draft.active,
              labelKey: PricingKeys.isActive,
              onChanged: readOnly
                  ? null
                  : (value) {
                      draft.active = value;
                      onChanged();
                    },
            ),
          ],
        ],
      ),
    );
  }
}
