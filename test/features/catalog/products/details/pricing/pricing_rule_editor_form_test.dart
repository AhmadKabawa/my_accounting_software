import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_sections.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import '../../../../../helpers/localized_app.dart';

class _Repository implements PricingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'rule editor renders independent line fields for each selected list',
    (tester) async {
      useTranslations(const Locale('ar'));
      setScreenSize(tester, const Size(900, 1100));
      await tester.pumpWidget(
        buildTestApp(
          locale: const Locale('ar'),
          home: Scaffold(
            body: PricingRuleV2EditorDialog(
              repository: _Repository(),
              embedded: true,
              lookups: const {},
              priceLists: const [
                PricingRulePriceList(id: 1, name: 'Retail', code: 'RTL'),
                PricingRulePriceList(id: 2, name: 'Wholesale', code: 'WSL'),
              ],
              rule: const PricingRule(
                name: 'Rule',
                lines: [
                  PricingRuleLine(
                    priceListId: 1,
                    calculationMethod: 'markup',
                    percentage: 30,
                    costBasis: 'last_purchase',
                    roundingIncrement: 1,
                  ),
                  PricingRuleLine(
                    priceListId: 2,
                    calculationMethod: 'margin',
                    percentage: 15,
                    costBasis: 'average',
                    roundingIncrement: 0.5,
                  ),
                ],
                targets: [
                  PricingRuleTarget(targetType: 'product', targetId: 7),
                  PricingRuleTarget(targetType: 'category', targetId: 2),
                ],
              ),
            ),
          ),
        ),
      );
      List<String> fieldValues(PricingKeys key) => tester
          .widgetList<AppTextField>(
            find.byWidgetPredicate(
              (widget) => widget is AppTextField && widget.labelKey == key,
            ),
          )
          .map((field) => field.controller.text)
          .toList();

      expect(fieldValues(PricingKeys.entityName), ['Rule']);
      expect(fieldValues(PricingKeys.percentage), ['30', '15']);
      expect(fieldValues(PricingKeys.ruleRounding), ['1', '0.5']);
      expect(find.text('Retail'), findsOneWidget);
      expect(find.text('Wholesale'), findsOneWidget);
      expect(
        tester
            .widget<PricingRuleV2TargetsSection>(
              find.byType(PricingRuleV2TargetsSection),
            )
            .selected,
        containsPair('product', {7}),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
