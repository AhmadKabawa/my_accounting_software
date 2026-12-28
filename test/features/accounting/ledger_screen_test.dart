import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_query.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/journal_detail_page.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_access.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_detail_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_list_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_list_page.dart';
import 'package:accounting_software/app/features/accounting/presentation/localization/ledger_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_models.dart';
import 'ledger_domain_test.dart' show period;
import '../../helpers/memory_storage.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';
import 'ledger_test_support.dart';

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        for (final kind in LedgerKind.values) {
          testWidgets('ACC-02/03 $kind $width $direction dark=$dark', (tester) async {
            final rtl = direction == TextDirection.rtl;
            useTranslations(Locale(rtl ? 'ar' : 'en'));
            final access = await ledgerAccess({const Permission('accounting.view')});
            addTearDown(access.close);
            sl.registerSingleton<AppSettingsManager>(AppSettingsManager(storage: MemoryStorage()));
            addTearDown(() => sl.reset());
            final repo = FakeLedgerRepository();
            final journal = kind == LedgerKind.journal;
            await pumpScreenMatrix(tester,
              home: BlocProvider<AccessCubit>.value(
                value: access,
                child: Scaffold(body: LedgerListPage(kind: kind,
                  query: const LedgerQuery(), repository: repo,
                  createJournal: (q) => JournalListCubit(repo, access, LedgerAccess.journalRead, repo.journals, q, FlashMessages()),
                  createPeriod: (q) => PeriodListCubit(repo, access, LedgerAccess.periodRead, repo.periods, q, FlashMessages()),
                )),
              ),
              width: width, direction: direction, dark: dark,
            );
            expect(find.text(journal ? 'J-7' : 'January 2026'), findsWidgets);
            expect(find.text(rtl ? LedgerKeys.generate.ar : LedgerKeys.generate.en), findsNothing);
          });
        }
        if (width == 360 || width == 1200) {
          testWidgets('ACC-02 detail $width $direction dark=$dark', (tester) async {
            final rtl = direction == TextDirection.rtl;
            useTranslations(Locale(rtl ? 'ar' : 'en'));
            final access = await ledgerAccess({const Permission('accounting.view')});
            addTearDown(access.close);
            final repo = FakeLedgerRepository();
            await pumpScreenMatrix(tester,
              home: BlocProvider<AccessCubit>.value(value: access,
                child: Scaffold(body: JournalDetailPage(createCubit: () => JournalDetailCubit(repo, access, 7)))),
              width: width, direction: direction, dark: dark,
            );
            expect(find.text('J-7'), findsOneWidget);
            expect(find.text(rtl ? LedgerKeys.reverse.ar : LedgerKeys.reverse.en), findsNothing);
          });
        }
      }
    }
  }

  testWidgets('equal access refreshes keep period lookups and journal rows; clear reloads', (tester) async {
    useTranslations(const Locale('en'));
    const read = Permission('accounting.view');
    final grants = {read};
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(LedgerTestAccess(grants)));
    addTearDown(access.close);
    await access.load();
    sl.registerSingleton<AppSettingsManager>(AppSettingsManager(storage: MemoryStorage()));
    addTearDown(() => sl.reset());
    final repo = FakeLedgerRepository();
    await pumpScreenMatrix(tester,
      home: BlocProvider<AccessCubit>.value(value: access,
        child: Scaffold(body: LedgerListPage(kind: LedgerKind.journal,
          query: const LedgerQuery(), repository: repo,
          createJournal: (q) => JournalListCubit(repo, access, LedgerAccess.journalRead, repo.journals, q, FlashMessages()),
          createPeriod: (q) => PeriodListCubit(repo, access, LedgerAccess.periodRead, repo.periods, q, FlashMessages()),
        )),
      ),
      width: 900, direction: TextDirection.ltr, dark: false,
    );
    expect(repo.optionCalls, 1);
    final initialRequests = repo.requests.length;
    grants.add(const Permission('sales.view'));
    await access.retry();
    await tester.pumpAndSettle();
    expect(repo.optionCalls, 1);
    expect(repo.requests, hasLength(initialRequests));
    access.clear();
    await tester.pumpAndSettle();
    expect(find.text('J-7'), findsNothing);
    expect(repo.optionCalls, 1);
    await access.load();
    await tester.pumpAndSettle();
    expect(repo.optionCalls, 2);
    expect(repo.requests, hasLength(initialRequests * 2));
    expect(find.text('J-7'), findsWidgets);
  });

  testWidgets('journal detail does not refetch for an equivalent scope', (tester) async {
    useTranslations(const Locale('en'));
    final access = await ledgerAccess({const Permission('accounting.view')});
    addTearDown(access.close);
    final repository = FakeLedgerRepository();
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: BlocProvider.value(
        value: access,
        child: Scaffold(body: JournalDetailPage(
          createCubit: () => JournalDetailCubit(repository, access, 7),
        )),
      ),
    );
    expect(repository.journalDetailCalls, 1);
    await access.retry();
    await tester.pumpAndSettle();
    expect(repository.journalDetailCalls, 1);
    expect(find.text('J-7'), findsOneWidget);

    access.clear();
    await tester.pumpAndSettle();
    expect(find.text('J-7'), findsNothing);
    expect(repository.journalDetailCalls, 1);
    await access.load();
    await tester.pumpAndSettle();
    expect(find.text('J-7'), findsOneWidget);
    expect(repository.journalDetailCalls, 2);
  });

  testWidgets('period deep link and typed permanent lock confirmation', (tester) async {
    useTranslations(const Locale('en'));
    final access = await ledgerAccess({LedgerAccess.manage, LedgerAccess.post}, global: true);
    addTearDown(access.close);
    sl.registerSingleton<AppSettingsManager>(AppSettingsManager(storage: MemoryStorage()));
    addTearDown(() => sl.reset());
    final repo = FakeLedgerRepository()..fiscal = period(PeriodStatus.closed);
    final router = GoRouter(initialLocation: '/accounting/periods?status=CLOSED&year=2026',
      routes: [
        GoRoute(path: '/accounting/periods', builder: (_, state) => BlocProvider.value(value: access,
          child: Scaffold(body: LedgerListPage(kind: LedgerKind.period,
            query: LedgerQuery.fromUri(state.uri.queryParameters, LedgerKind.period), repository: repo,
            createJournal: (q) => JournalListCubit(repo, access, LedgerAccess.journalRead, repo.journals, q, FlashMessages()),
            createPeriod: (q) => PeriodListCubit(repo, access, LedgerAccess.periodRead, repo.periods, q, FlashMessages()),
          )))),
      ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(buildTestApp(router: router, direction: TextDirection.ltr));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.queryParameters['status'], 'CLOSED');
    await tester.ensureVisible(find.text('January 2026').first);
    await tester.tap(find.text('January 2026').first);
    await tester.pumpAndSettle();
    expect(repo.periodDetailCalls, 1);
    final initialCounts = repo.requests.length;
    await access.retry();
    await tester.pumpAndSettle();
    expect(repo.periodDetailCalls, 1);
    expect(repo.requests, hasLength(initialCounts));
    await tester.ensureVisible(find.text(LedgerKeys.lockPeriod.en).first);
    await tester.tap(find.text(LedgerKeys.lockPeriod.en).first);
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(AppButton, CommonKeys.confirm.en);
    expect(tester.widget<AppButton>(confirm).onPressed, isNull);
    final input = find.byType(AppTextField).last;
    await tester.enterText(input, 'January 2026');
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.fiscal.status, PeriodStatus.locked);
    expect(repo.transitions, 1);
  });
}
