import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_editor.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/pages/banks_page.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/pages/bank_accounts_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements BanksRepository {}
class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}
class _GetCurrencies extends Mock implements GetCurrenciesUseCase {}

const _bank = Bank(id: 1, draft: BankDraft(name: 'Test Bank'), active: true);
const _account = BankAccount(
  id: 2, active: true,
  draft: BankAccountDraft(bankId: 1, currencyId: 2, name: 'Current account'),
);
PaginatedResult<T> _page<T>(List<T> rows) => PaginatedResult(
  items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1,
);

void main() {
  late _Repository repository;
  late AccessCubit access;
  late _GetCurrencies getCurrencies;
  setUp(() async {
    registerFallbackValue(const BankQuery());
    repository = _Repository();
    registerFallbackValue(const CurrencyListQuery());
    getCurrencies = _GetCurrencies();
    when(() => getCurrencies(any())).thenAnswer((_) async => Right(
      PaginatedResult<Currency>(
        items: const [],
        totalCount: 0,
        currentPage: 1,
        totalPages: 0,
      ),
    ));
    sl.registerSingleton<BanksRepository>(repository);
    when(() => repository.byId(1)).thenAnswer((_) async => const Right(_bank));
    when(() => repository.banks(any())).thenAnswer(
      (_) async => Right(_page([_bank])),
    );
    when(() => repository.accounts(1, any())).thenAnswer(
      (_) async => Right(_page([_account])),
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
        branches: [], warehouses: [], posTerminals: [],
      ),
    ));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    await access.load();
    sl.registerFactory<CurrencyOptionsCubit>(
      () => CurrencyOptionsCubit(getCurrencies, access),
    );
  });
  tearDown(() async {
    await access.close();
    await sl.unregister<BanksRepository>();
    await sl.unregister<CurrencyOptionsCubit>();
    await sl.unregister<AppSettingsManager>();
  });

  test('accounts is a registered stable ID route', () {
    expect(BanksRoutes.all, contains(BanksRoutes.accounts));
    expect(BanksRoutes.accounts.path, '/finance/banks/:id/accounts');
  });

  testWidgets(
    'direct link missing parent does not construct a child list',
    (tester) async {
    when(() => repository.byId(99)).thenAnswer((_) async => const Right(null));
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(value: access,
        child: Scaffold(body: BankAccountsPage(
          id: 99, repository: repository,
          createCubit: (_) => throw StateError('Child list must not load'),
        )),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();
    expect(find.text(ErrorKeys.notFound.en), findsOneWidget);
    verify(() => repository.byId(99)).called(1);
    verifyNever(() => repository.accounts(any(), any()));
  });

  testWidgets('direct bank account link denies access before parent lookup',
      (tester) async {
    final deniedRepository = _Access();
    when(deniedRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'denied',
        username: 'denied',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {},
        branches: [],
        warehouses: [],
        posTerminals: [],
      ),
    ));
    final denied = AccessCubit(
      getMyAccess: GetMyAccessUseCase(deniedRepository),
    );
    await denied.load();
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(
        value: denied,
        child: BankAccountsPage(
          id: 1,
          repository: repository,
          createCubit: (_) => throw StateError('Must not create a child list'),
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));
    await tester.pumpAndSettle();

    expect(find.byType(FinanceAccessPage), findsOneWidget);
    verifyNever(() => repository.byId(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await denied.close();
  });

  testWidgets('bank-specific access denial stays inside the finance shell',
      (tester) async {
    when(() => repository.byId(1)).thenAnswer(
      (_) async => const Left(PermissionFailure()),
    );
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(
        value: access,
        child: Scaffold(
          body: BankAccountsPage(
            id: 1,
            repository: repository,
            createCubit: (_) => throw StateError('Must not create a child list'),
          ),
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));
    await tester.pumpAndSettle();

    expect(find.byType(FinanceStatusPage), findsOneWidget);
    expect(find.text(ErrorKeys.permission.en), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets('direct account link back breadcrumb returns to banks root',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/finance/banks/1/accounts',
      routes: [
        GoRoute(
          path: '/finance/banks',
          builder: (_, _) => const Scaffold(body: Text('Banks root')),
        ),
        GoRoute(
          path: '/finance/banks/:id/accounts',
          builder: (_, state) => BlocProvider.value(
            value: access,
            child: Scaffold(
              body: BankAccountsPage(
                id: int.parse(state.pathParameters['id']!),
                repository: repository,
                createCubit: (parent) => BankAccountsCubit(
                  repository,
                  BankAccess(access),
                  FlashMessages(),
                  parent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(buildTestApp(
      router: router,
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(BankKeys.banks.en));
    await tester.pumpAndSettle();

    expect(find.text('Banks root'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
  });

  testWidgets('view-only bank actions are visible and disabled with reason',
      (tester) async {
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(
        value: access,
        child: Scaffold(
          body: BanksPage(
            createBanks: () => BanksListCubit(
              repository,
              BankAccess(access),
              FlashMessages(),
            ),
          ),
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();

    final editFinder = find.ancestor(
      of: find.byTooltip(BankKeys.edit.en),
      matching: find.byType(AppIconButton),
    );
    expect(editFinder, findsOneWidget);
    final edit = tester.widget<AppIconButton>(editFinder);
    expect(edit.onPressed, isNull);
    expect(edit.disabledReasonKey, BankKeys.permissionRequired);
    expect(find.text(BankKeys.newBank.en), findsNothing);

    await tester.tap(find.byTooltip(CatalogUiKeys.moreActions.en));
    await tester.pumpAndSettle();
    expect(find.text(BankKeys.deactivate.en), findsOneWidget);
    expect(find.text(BankKeys.delete.en), findsOneWidget);
    expect(find.text(BankKeys.permissionRequired.en), findsWidgets);
  });

  testWidgets('bank delete stays disabled with its usage-policy reason',
      (tester) async {
    final managerRepository = _Access();
    when(managerRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'manager',
        username: 'manager',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {Permissions.finance.manage},
        branches: [],
        warehouses: [],
        posTerminals: [],
      ),
    ));
    final manager = AccessCubit(
      getMyAccess: GetMyAccessUseCase(managerRepository),
    );
    await manager.load();
    await tester.pumpWidget(buildTestApp(
      home: BlocProvider.value(
        value: manager,
        child: Scaffold(
          body: BanksPage(
            createBanks: () => BanksListCubit(
              repository,
              BankAccess(manager),
              FlashMessages(),
            ),
          ),
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
      theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(CatalogUiKeys.moreActions.en));
    await tester.pumpAndSettle();
    expect(find.text(BankKeys.delete.en), findsOneWidget);
    expect(find.text(BankKeys.deleteUnavailable.en), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await manager.close();
  });

  testWidgets('bank editor validates and retains entered name on repository failure',
      (tester) async {
    final accessRepo = _Access();
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(userId: 'editor', username: 'editor', email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {Permissions.finance.manage},
        branches: [], warehouses: [], posTerminals: []),
    ));
    final writeAccess = AccessCubit(
      getMyAccess: GetMyAccessUseCase(accessRepo),
    );
    await writeAccess.load();
    final cubit = BanksListCubit(
      repository,
      BankAccess(writeAccess),
      FlashMessages(),
    );
    addTearDown(cubit.close);
    addTearDown(writeAccess.close);
    registerFallbackValue(const BankDraft(name: ''));
    when(() => repository.saveBank(any(), id: any(named: 'id')))
        .thenAnswer((_) async => const Left(ValidationFailure()));
    useTranslations(const Locale('en'));
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(body: BankEditor(cubit: cubit)),
      locale: const Locale('en'), direction: TextDirection.ltr, theme: AppTheme.light(),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(EntityEditor), findsOneWidget);
    final save = find.text(CommonKeys.save.en);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(BankKeys.invalid.en), findsOneWidget);
    verifyNever(() => repository.saveBank(any(), id: any(named: 'id')));
    await tester.enterText(find.byType(EditableText).last, 'New bank');
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    verify(() => repository.saveBank(
      const BankDraft(name: 'New bank', code: ''), id: null,
    )).called(1);
    expect(find.text('New bank'), findsOneWidget);
    expect(find.byType(EntityEditor), findsOneWidget);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        for (final accounts in [false, true]) {
          testWidgets('banks accounts=$accounts $width $direction $brightness',
              (tester) async {
            setScreenSize(tester, Size(width, 900));
            final locale = direction == TextDirection.rtl
                ? const Locale('ar') : const Locale('en');
            useTranslations(locale);
            final grants = BankAccess(access);
            final messages = FlashMessages();
            await tester.pumpWidget(buildTestApp(
              home: BlocProvider.value(
                value: access,
                child: accounts
                    ? Scaffold(
                        body: BankAccountsPage(
                          id: 1,
                          repository: repository,
                          createCubit: (parent) => BankAccountsCubit(
                            repository, grants, messages, parent,
                          ),
                        ),
                      )
                    : Scaffold(
                        body: BanksPage(
                          createBanks: () => BanksListCubit(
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
            expect(find.text(accounts ? _account.draft.name : _bank.draft.name),
                findsWidgets);
            if (accounts) {
              final filtersLabel = direction == TextDirection.rtl
                  ? CatalogUiKeys.filters.ar
                  : CatalogUiKeys.filters.en;
              await tester.tap(find.text(filtersLabel));
              await tester.pumpAndSettle();
              expect(find.byType(CoreEntityPickerField<int>), findsOneWidget);
              final editLabel = direction == TextDirection.rtl
                  ? BankKeys.edit.ar
                  : BankKeys.edit.en;
              final editFinder = find.ancestor(
                of: find.byTooltip(editLabel),
                matching: find.byType(AppIconButton),
              );
              expect(editFinder, findsOneWidget);
              expect(
                tester.widget<AppIconButton>(editFinder).onPressed,
                isNull,
              );
              expect(
                tester.widget<AppIconButton>(editFinder).disabledReasonKey,
                BankKeys.permissionRequired,
              );
            }
            final key = accounts ? BankKeys.newAccount : BankKeys.newBank;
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
