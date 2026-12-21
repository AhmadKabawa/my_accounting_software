import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balances_repository.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_cubit.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_page.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import '../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}
class _GetCurrencies extends Mock implements GetCurrenciesUseCase {}

class _Repository implements BalancesRepository {
  final queries = <BalanceQuery>[];
  bool fail = false;
  @override
  Future<Either<Failure, PaginatedResult<BalanceRow>>> read(
    BalanceQuery query, BalanceScope scope,
  ) async {
    queries.add(query);
    if (fail) return const Left(UnexpectedFailure());
    return Right(PaginatedResult(
      items: [
        BalanceRow(id: 1, name: query.tab.name, currencyId: 2,
          currencyCode: 'USD', type: query.tab == BalanceTab.accounts ? 'BANK' : 'PERSON',
          isAccount: query.tab == BalanceTab.accounts,
          incoming: Money.parse('100.01', 2),
          outgoing: Money.parse('20', 2), net: Money.parse('80.01', 2)),
      ],
      totalCount: 1, totalPages: 1, currentPage: query.page,
    ));
  }
}

Future<AccessCubit> _access(bool admin) async {
  final repo = _Access();
  when(repo.getMyAccess).thenAnswer((_) async => Right(AccessSnapshot(
    userId: 'u', username: 'test', email: null, isSuperAdmin: admin,
    roles: [], permissions: {Permissions.finance.view},
    branches: const [
      AccessBranch(id: 1, code: 'A', name: 'Branch A', canView: true, canOperate: false),
    ],
    warehouses: [], posTerminals: [],
  )));
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  await access.load();
  return access;
}

void main() {
  test('tab and branch changes never retain stale rows under the new scope', () async {
    final access = await _access(true);
    final repo = _Repository();
    final cubit = BalancesCubit(repo, access, FlashMessages());
    await cubit.load();
    expect(cubit.state.result?.items.single.name, 'customers');
    repo.fail = true;
    await cubit.setTab(BalanceTab.suppliers);
    expect(cubit.state.result, isNull);
    expect(cubit.state.failure, isA<UnexpectedFailure>());
    repo.fail = false;
    await cubit.setQuery(cubit.state.query.copyWith(branchId: 1, pageSize: 50));
    expect(repo.queries.last.branchId, 1);
    expect(repo.queries.last.pageSize, 50);
    expect(cubit.state.result?.items.single.name, 'suppliers');
    await cubit.close();
    await access.close();
  });

  testWidgets('restricted scope explains block and never creates list or requests data', (tester) async {
    setScreenSize(tester, const Size(900, 900));
    useTranslations(const Locale('en'));
    final access = await _access(false);
    await tester.pumpWidget(buildTestApp(home: Scaffold(body: BalancesPage(
      access: access, createCubit: () => throw StateError('must not fetch'),
    ))));
    await tester.pumpAndSettle();
    expect(find.text(BalanceKeys.scopePending.en), findsOneWidget);
    expect(find.byType(AppTabs), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await access.close();
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('balances $width $direction $brightness', (tester) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl ? const Locale('ar') : const Locale('en');
          useTranslations(locale);
          final access = await _access(true);
          final repo = _Repository();
          final settings = _Settings();
          when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
              .thenAnswer((_) async => null);
          sl.registerSingleton<AppSettingsManager>(settings);
          registerFallbackValue(const CurrencyListQuery());
          final currencies = _GetCurrencies();
          when(() => currencies(any())).thenAnswer((_) async => const Right(
            PaginatedResult<Currency>(items: [], totalCount: 0, currentPage: 1, totalPages: 1),
          ));
          sl.registerFactory<CurrencyOptionsCubit>(() => CurrencyOptionsCubit(currencies, access));
          addTearDown(() async {
            await sl.unregister<AppSettingsManager>();
            await sl.unregister<CurrencyOptionsCubit>();
            await access.close();
          });
          final cubit = BalancesCubit(repo, access, FlashMessages());
          await tester.pumpWidget(buildTestApp(
            home: Scaffold(body: BalancesPage(access: access, createCubit: () => cubit)),
            locale: locale, direction: direction,
            theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(AppTabs), findsOneWidget);
          expect(find.text('customers'), findsWidgets);
          final tabs = tester.widget<AppTabs>(find.byType(AppTabs));
          tabs.onChanged!(BalanceTab.accounts.index);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('accounts'), findsWidgets);
          expect(find.text('customers'), findsNothing);
          expect(repo.queries.last.tab, BalanceTab.accounts);
          if (width >= 900) {
            expect(find.text(direction == TextDirection.rtl ? CatalogUiKeys.filters.ar : CatalogUiKeys.filters.en), findsWidgets);
            final pagination = tester.widget<AppPaginationBar>(find.byType(AppPaginationBar));
            pagination.onPageSizeChanged!(50);
            await tester.pumpAndSettle();
            expect(repo.queries.last.pageSize, 50);
          }
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
