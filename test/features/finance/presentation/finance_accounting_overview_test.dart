import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/ledger_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/localized_app.dart';
import '../../accounting/accounting_screen_test.dart' show accessFor;

void main() {
  testWidgets('post-only reader sees journal but not chart or periods', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.post'));
    addTearDown(access.close);
    await tester.pumpWidget(buildTestApp(home: BlocProvider.value(
      value: access, child: const Scaffold(body: FinanceOverviewScreen()),
    )));
    await tester.pumpAndSettle();
    expect(find.text(LedgerKeys.journal.en), findsOneWidget);
    expect(find.text(LedgerKeys.periods.en), findsNothing);
    expect(find.text(AccountingKeys.chart.en), findsNothing);
  });

  testWidgets('accounting-only reader sees finance overview cards', (tester) async {
    useTranslations(const Locale('en'));
    final access = await accessFor(const Permission('accounting.view'));
    addTearDown(access.close);
    await tester.pumpWidget(buildTestApp(home: BlocProvider.value(
      value: access, child: const Scaffold(body: FinanceOverviewScreen()),
    )));
    await tester.pumpAndSettle();
    expect(find.text(AccountingKeys.chart.en), findsOneWidget);
    expect(find.text(AccountingKeys.mapping.en), findsOneWidget);
    expect(find.text(LedgerKeys.journal.en), findsOneWidget);
    expect(find.text(LedgerKeys.periods.en), findsOneWidget);
  });
}
