import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/pages/cashbox_currencies_page.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements CashboxesRepository {}
class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}
class _GetCurrencies extends Mock implements GetCurrenciesUseCase {}
class _CurrencyOptions extends CurrencyOptionsCubit {
  _CurrencyOptions(AccessCubit access) : super(_GetCurrencies(), access);
  @override
  Future<void> load() async => emit(const CurrencyOptionsState(canRead: true));
}

const _cashbox = Cashbox(
  id: 1, active: true,
  draft: CashboxDraft(branchId: 1, name: 'Test Cashbox', code: 'C'),
);
const _currency = CashboxCurrency(
  id: 2, cashboxId: 1, currencyId: 2, active: true,
  currency: CashboxReference(id: 2, name: 'US Dollar', code: 'USD'),
);
PaginatedResult<T> _page<T>(List<T> rows) => PaginatedResult(
  items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1,
);

void main() {
  late _Repository repository;
  late AccessCubit access;
  setUp(() async {
    registerFallbackValue(const CashboxQuery());
    repository = _Repository();
    when(() => repository.byId(1)).thenAnswer((_) async => const Right(_cashbox));
    when(() => repository.cashboxes(any())).thenAnswer(
      (_) async => Right(_page([_cashbox])),
    );
    when(() => repository.currencies(1, any())).thenAnswer(
      (_) async => Right(_page([_currency])),
    );
    final settings = _Settings();
    when(() => settings.getViewMode(any(),
      deviceClass: any(named: 'deviceClass'),
    )).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);
    final accessRepo = _Access();
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'u', username: 'u', email: null, isSuperAdmin: false,
        roles: [], permissions: {Permissions.finance.view},
        branches: const [
          AccessBranch(id: 1, code: 'A', name: 'A',
              canView: true, canOperate: false),
        ], warehouses: [], posTerminals: [],
      ),
    ));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    await access.load();
    sl.registerFactory<CurrencyOptionsCubit>(() => _CurrencyOptions(access));
    sl.registerFactory<CashboxStatsCubit>(
      () => CashboxStatsCubit(repository, CashboxAccess(access)),
    );
  });
  tearDown(() async {
    await sl.unregister<CashboxStatsCubit>();
    await sl.unregister<CurrencyOptionsCubit>();
    await access.close();
    await sl.unregister<AppSettingsManager>();
  });

  test('currencies is a registered stable ID route', () {
    expect(CashboxesRoutes.all, contains(CashboxesRoutes.currencies));
    expect(CashboxesRoutes.currencies.path, '/finance/cashboxes/:id/currencies');
  });

  testWidgets('direct link missing parent does not construct a child list', (tester) async {
    when(() => repository.byId(99)).thenAnswer((_) async => const Right(null));
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(value: access,
        child: Scaffold(body: CashboxCurrenciesPage(
          id: 99, repository: repository,
          createCubit: (_) => throw StateError('Child list must not load'),
        )),
      ),
      locale: const Locale('en'), direction: TextDirection.ltr, theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();
    expect(find.text(ErrorKeys.notFound.en), findsOneWidget);
    verify(() => repository.byId(99)).called(1);
    verifyNever(() => repository.currencies(any(), any()));
  });

  testWidgets('direct link refuses a cashbox outside readable branches', (tester) async {
    when(() => repository.byId(2)).thenAnswer((_) async => const Right(
      Cashbox(id: 2, active: true,
        draft: CashboxDraft(branchId: 99, name: 'Hidden', code: 'H')),
    ));
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(value: access,
        child: Scaffold(body: CashboxCurrenciesPage(
          id: 2, repository: repository,
          createCubit: (_) => throw StateError('Denied child list must not load'),
        )),
      ),
      locale: const Locale('en'), direction: TextDirection.ltr, theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();
    expect(find.text(ErrorKeys.permission.en), findsOneWidget);
    expect(find.text('Hidden'), findsNothing);
    verifyNever(() => repository.currencies(any(), any()));
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        for (final accounts in [false, true]) {
          testWidgets('cashboxes accounts=$accounts $width $direction $brightness',
              (tester) async {
            setScreenSize(tester, Size(width, 900));
            final locale = direction == TextDirection.rtl
                ? const Locale('ar') : const Locale('en');
            useTranslations(locale);
            final grants = CashboxAccess(access);
            final messages = FlashMessages();
            await tester.pumpWidget(buildTestApp(
              home: BlocProvider.value(
                value: access,
                child: accounts
                    ? Scaffold(
                        body: CashboxCurrenciesPage(
                          id: 1,
                          repository: repository,
                          createCubit: (parent) => CashboxCurrenciesCubit(
                            repository, grants, messages, parent,
                          ),
                        ),
                      )
                    : Scaffold(
                        body: CashboxesPage(
                          createCashboxes: () => CashboxesListCubit(
                            repository, grants, messages,
                          ),
                        ),
                      ),
              ),
              locale: locale, direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark() : AppTheme.light(),
            ));
            await tester.pumpAndSettle();
            expect(find.text(accounts ? _currency.currency!.name : _cashbox.draft.name),
                findsWidgets);
            final key = accounts ? CashboxKeys.newCurrency : CashboxKeys.newCashbox;
            expect(find.text(direction == TextDirection.rtl ? key.ar : key.en),
                findsNothing);
            expect(find.byType(Scaffold), findsOneWidget);
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          });
        }
      }
    }
  }
}
