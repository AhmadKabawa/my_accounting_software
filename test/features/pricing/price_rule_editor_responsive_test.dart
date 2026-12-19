import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import '../../helpers/screen_matrix.dart';

class _Repository implements PricingRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'v2 product assignment editor fits the 360/600/900/1200 RTL matrix',
    (tester) async {
      for (final width in [360.0, 600.0, 900.0, 1200.0]) {
        final repository = _Repository();
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: TextDirection.rtl,
          dark: false,
          home: Scaffold(
            body: PricingRuleV2EditorDialog(
              repository: repository,
              priceLists: const [
                PricingRulePriceList(
                  id: 2,
                  name: 'Retail',
                  code: 'RETAIL',
                  currencyCode: 'USD',
                ),
              ],
              lookups: const {},
              lockedProductId: 77,
              initialPriceListId: 2,
              initialPriority: -3,
            ),
          ),
        );
      }
    },
  );

  testWidgets('rule editor is dirty only after a real change', (tester) async {
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.rtl,
      dark: false,
      home: Scaffold(
        body: PricingRuleV2EditorDialog(
          repository: _Repository(),
          priceLists: const [],
          lookups: const {},
          lockedProductId: 77,
        ),
      ),
    );
    bool dirty() =>
        tester.widget<AppFormDialog>(find.byType(AppFormDialog)).dirty;
    expect(dirty(), isFalse);
    await tester.enterText(find.byType(TextFormField).first, 'Rule');
    await tester.pump();
    expect(dirty(), isTrue);
    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.pump();
    expect(dirty(), isFalse);
  });
}
