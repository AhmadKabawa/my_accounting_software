import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_count_summary.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('finance cards show server counts and reload on scope change', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    var loads = 0;
    var toggles = 0;
    Future<void> render(int branch, int total) async {
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: FinanceCountSummary(
              requestKey: branch,
              totalLabel: CommonKeys.appName,
              draftLabel: CommonKeys.save,
              total: total,
              loading: false,
              refreshing: false,
              draftSelected: false,
              loadDraftCount: () async {
                loads++;
                return branch == 2 ? null : 17;
              },
              toggleDraft: () => toggles++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await render(1, 120);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    await tester.tap(find.text(CommonKeys.save.en));
    expect(toggles, 1);
    await render(1, 119);
    expect(loads, 1);
    await render(2, 5);
    expect(loads, 2);
    expect(find.text('17'), findsNothing);
    expect(find.text(CommonKeys.unavailable.en), findsOneWidget);
  });
}
