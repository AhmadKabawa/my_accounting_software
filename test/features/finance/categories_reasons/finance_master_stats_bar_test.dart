import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_bar.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_cubit.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('failed summary counts display an em dash instead of zero',
      (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const Scaffold(
        body: FinanceMasterStatsBar(
          kind: FinanceMasterKind.expenseCategory,
          query: FinanceMasterQuery(),
          state: FinanceMasterStatsState(
            counts: {
              'status:all': null,
              'status:active': null,
              'status:inactive': null,
            },
          ),
          onSelected: _ignore,
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));

    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('0'), findsNothing);
  });

  testWidgets('payment reason cards render three rows and include unset type',
      (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const Scaffold(
        body: FinanceMasterStatsBar(
          kind: FinanceMasterKind.paymentReason,
          query: FinanceMasterQuery(kind: FinanceMasterKind.paymentReason),
          state: FinanceMasterStatsState(
            kind: FinanceMasterKind.paymentReason,
            counts: {},
          ),
          onSelected: _ignore,
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));

    expect(find.byType(ListStatsBar<String>), findsNWidgets(3));
    expect(find.text('—'), findsNWidgets(13));
    expect(find.text('Not set'), findsOneWidget);
  });
}

void _ignore(String _) {}
