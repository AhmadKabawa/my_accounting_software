import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb_keys.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('breadcrumb shows finance and the selected section', (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const FinanceBreadcrumb(section: CashboxKeys.cashboxes),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));

    expect(find.text(NavKeys.finance.en), findsOneWidget);
    expect(find.text(CashboxKeys.cashboxes.en), findsOneWidget);
    expect(find.text(FinanceBreadcrumbKeys.loadingParent.en), findsNothing);
  });

  testWidgets('breadcrumb shows a resolved parent name', (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const FinanceBreadcrumb(
        section: CashboxKeys.cashboxes,
        parentName: 'Main cashbox',
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));

    expect(find.text('Main cashbox'), findsOneWidget);
  });

  testWidgets('breadcrumb shows the parent while its identity is loading',
      (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const FinanceBreadcrumb(
        section: CashboxKeys.cashboxes,
        parentLoading: true,
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));

    expect(find.text(FinanceBreadcrumbKeys.loadingParent.en), findsOneWidget);
  });

  testWidgets('breadcrumb omits an absent parent', (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: const FinanceBreadcrumb(section: CashboxKeys.cashboxes),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));

    expect(find.text(NavKeys.finance.en), findsOneWidget);
    expect(find.text(CashboxKeys.cashboxes.en), findsOneWidget);
    expect(find.text(FinanceBreadcrumbKeys.loadingParent.en), findsNothing);
  });
}
