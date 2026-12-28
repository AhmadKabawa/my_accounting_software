import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/accounting_keys.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/ledger_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/pages/currencies/currencies_list_config.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_list_config.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:accounting_software/app/shell/destinations.dart';
import 'package:accounting_software/app/features/org/presentation/organization_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/localized_app.dart';
import '../../accounting/accounting_screen_test.dart' show accessFor;

void main() {
  for (final (permission, allowed) in [
    ('accounting.post', false),
    ('accounting.view', true),
    ('masterdata.manage', true),
  ]) {
    testWidgets('bank visibility matches the sidebar for $permission', (tester) async {
      useTranslations(const Locale('en'));
      final access = await accessFor(Permission(permission));
      addTearDown(access.close);
      await tester.pumpWidget(buildTestApp(home: BlocProvider.value(
        value: access,
        child: const Scaffold(body: FinanceOverviewScreen()),
      )));
      await tester.pumpAndSettle();
      expect(find.text(BankKeys.banks.en), allowed ? findsOneWidget : findsNothing);
      final finance = filterDestinations(appDestinations, access.can)
          .singleWhere((destination) => destination.item.label == NavKeys.finance);
      expect(finance.item.children.any((entry) => entry.path == BanksRoutes.banks.path), allowed);
    });
  }

  for (final (path, breadcrumb) in [
    (CurrenciesRoutes.currencies.path, currenciesListConfig.breadcrumb!),
    (ExchangeRatesRoutes.exchangeRates.path, exchangeRatesListConfig.breadcrumb!),
  ]) {
    testWidgets('the breadcrumb on $path returns to finance', (tester) async {
      useTranslations(const Locale('en'));
      final router = GoRouter(
        initialLocation: path,
        routes: [
          GoRoute(path: '/finance', builder: (_, _) => const Scaffold(body: Text('Finance parent'))),
          GoRoute(path: path, builder: (context, _) => Scaffold(body: breadcrumb(context))),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(buildTestApp(router: router, direction: TextDirection.ltr));
      await tester.pumpAndSettle();
      await tester.tap(find.text(NavKeys.finance.en));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/finance');
    });
  }

  testWidgets('finance overview owns the currency and exchange-rate links', (tester) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1250, 900));
    final access = await accessFor(const Permission('finance.view'));
    addTearDown(access.close);
    final router = GoRouter(
      initialLocation: '/finance',
      routes: [
        GoRoute(path: '/finance', builder: (_, _) => const Scaffold(body: FinanceOverviewScreen())),
        GoRoute(path: '/org', builder: (_, _) => const Scaffold(body: OrganizationOverviewScreen())),
        GoRoute(path: CurrenciesRoutes.currencies.path, builder: (_, _) => const Text('Currency destination')),
        GoRoute(path: ExchangeRatesRoutes.exchangeRates.path, builder: (_, _) => const Text('Rate destination')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(BlocProvider.value(
      value: access,
      child: buildTestApp(router: router, direction: TextDirection.ltr),
    ));
    await tester.pumpAndSettle();
    for (final (title, path) in [
      (CurrenciesKeys.title.en, CurrenciesRoutes.currencies.path),
      (ExchangeRatesKeys.title.en, ExchangeRatesRoutes.exchangeRates.path),
    ]) {
      final card = find.text(title);
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, path);
      router.go('/finance');
      await tester.pumpAndSettle();
    }
    router.go('/org');
    await tester.pumpAndSettle();
    expect(find.text(CurrenciesKeys.title.en), findsNothing);
    expect(find.text(ExchangeRatesKeys.title.en), findsNothing);
  });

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
