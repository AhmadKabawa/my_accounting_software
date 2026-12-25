import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stat_card/app_stat_card.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_bar.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('status cards use Core cards and drive the active filter', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    String? selected;
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: BankStatsBar(
          query: const BankQuery(),
          state: const BankStatsState(
            counts: {'all': 12, 'active': 9, 'inactive': 3},
          ),
          onSelected: (value) => selected = value,
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));

    expect(find.byType(AppStatCard), findsNWidgets(3));
    await tester.tap(find.text(BankKeys.active.en));
    expect(selected, 'active');
  });
}
