import '../payments/payment_fixture.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart'
    show PaymentVouchersScreen;
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_editor_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/set_currency_active_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/pages/currencies/currencies_screen.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_latest_approved_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/set_exchange_rate_approval_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/pages/exchange_rates/exchange_rates_screen.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import '../support/fake_finance_repositories.dart';
import '../expenses/expense_test_support.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_editor.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_submission.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_storage.dart';
import '../../../helpers/screen_matrix.dart';

class _NoopAccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {},
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

class _EmptyCountryLookup implements CurrencyCountryLookup {
  @override
  Future<Either<Failure, List<CountryOption>>> search(String query) async => const Right([]);
  @override
  Future<Either<Failure, CountryOption?>> byId(int id) async => const Right(null);
}

class _StaticCountryPickerCubit extends CountryPickerCubit {
  _StaticCountryPickerCubit() : super(_EmptyCountryLookup());
  @override
  Future<void> search(String query) async {}
}

class _StaticCurrencyOptionsCubit extends CurrencyOptionsCubit {
  _StaticCurrencyOptionsCubit(AccessCubit access)
    : super(GetCurrenciesUseCase(FakeCurrencyRepository()), access);
  @override
  Future<void> load() async {}
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  testWidgets('a supplier opens a voucher over the originating route', (
    tester,
  ) async {
    final access = AccessCubit(
      getMyAccess: GetMyAccessUseCase(_VoucherAccess()),
    );
    await access.load();
    final repository = VoucherRepo();
    sl.registerSingleton<PaymentVouchersRepository>(repository);
    sl.registerFactory<PaymentLookups>(VoucherRefs.new);
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      buildTestApp(
        home: BlocProvider.value(
          value: access,
          child: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  const Text('Supplier profile'),
                  GestureDetector(
                    onTap: () => FinanceRoutes.launchPayment(
                      context,
                      customer: false,
                      branch: 1,
                      partyId: 1,
                    ),
                    child: const Text('Open voucher'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open voucher'));
    await tester.pumpAndSettle();
    expect(find.text('Supplier profile'), findsOneWidget);
    expect(find.byType(EntityEditor), findsOneWidget);
    expect(repository.reads, 0);
    final navigator = Navigator.of(
      tester.element(find.text('Supplier profile')),
    );
    expect(navigator.canPop(), isTrue);
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(EntityEditor), findsNothing);
    expect(find.text('Supplier profile'), findsOneWidget);
    expect(navigator.canPop(), isFalse);
  });
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in [TextDirection.rtl, TextDirection.ltr]) {
      for (final dark in [false, true]) {
        for (final screen in <Widget>[
          PaymentVouchersScreen(
            createCubit: () => sl<PaymentVouchersListCubit>(),
          ),
          PaymentEditorScreen(
            id: 5,
            repository: VoucherRepo(),
            createLookups: VoucherRefs.new,
          ),
        ]) {
          testWidgets('voucher ${screen.runtimeType} $width $direction $dark', (
            tester,
          ) async {
            final access = AccessCubit(
              getMyAccess: GetMyAccessUseCase(_VoucherAccess()),
            );
            await access.load();
            sl.registerSingleton<AccessCubit>(access);
            sl.registerSingleton<AppSettingsManager>(
              AppSettingsManager(storage: MemoryStorage()),
            );
            sl.registerSingleton<PaymentVouchersRepository>(VoucherRepo());
            sl.registerFactory<PaymentLookups>(VoucherRefs.new);
            sl.registerFactory(
              () => PaymentVouchersListCubit(
                repository: sl(),
                flashMessages: FlashMessages(),
                createLookups: VoucherRefs.new,
              ),
            );
            addTearDown(() async {
              await access.close();
              await sl.reset();
            });
            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              home: BlocProvider.value(
                value: access,
                child: Scaffold(body: screen),
              ),
            );
            final amount = screen is PaymentVouchersScreen
                ? '123,456,789,012.34'
                : '123456789012';
            expect(find.textContaining(amount), findsWidgets);
          });
        }
        testWidgets('expense editor $width / $direction / dark=$dark', (
          tester,
        ) async {
          final access = await expenseAccess();
          final repository = ExpensesFake();
          final submission = ExpenseSubmission(
            repository,
            access,
            4,
            originalId: 8,
          );
          final lookups = (await repository.lookups(
            4,
            readParties: true,
          )).getOrElse(() => throw StateError('lookups'));
          final api = ExpenseApiFake();
          addTearDown(() async {
            await submission.close();
            await access.close();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: ExpenseEditor(
                submission: submission,
                lookups: lookups,
                receipts: ExpenseReceipts(api, StorageImageUploader(api)),
                original: sampleExpense(),
              ),
            ),
          );
          expect(find.byType(ExpenseEditor), findsOneWidget);
        });
        testWidgets(
          'currencies screen renders at $width / $direction / dark=$dark',
          (tester) async {
            final repo = FakeCurrencyRepository();
            sl.registerFactory<FlashMessages>(FlashMessages.new);
            sl.registerSingleton<AppSettingsManager>(
              AppSettingsManager(storage: MemoryStorage()),
            );
            sl.registerFactory<CountryPickerCubit>(
              _StaticCountryPickerCubit.new,
            );
            sl.registerFactory<CurrenciesListCubit>(
              () => CurrenciesListCubit(
                getCurrencies: GetCurrenciesUseCase(repo),
                setCurrencyActive: SetCurrencyActiveUseCase(repo),
                flashMessages: sl(),
              ),
            );
            addTearDown(() => sl.reset());
            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              home: BlocProvider<AccessCubit>(
                create: (_) => AccessCubit(
                  getMyAccess: GetMyAccessUseCase(_NoopAccessRepository()),
                )..load(),
                child: const Scaffold(body: CurrenciesScreen()),
              ),
            );
            expect(find.byType(CurrenciesScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
        testWidgets(
          'exchange-rates screen renders at $width / $direction / dark=$dark',
          (tester) async {
            final repo = FakeExchangeRatesRepository();
            sl.registerFactory<FlashMessages>(FlashMessages.new);
            sl.registerSingleton<AppSettingsManager>(
              AppSettingsManager(storage: MemoryStorage()),
            );
            sl.registerFactory<AccessCubit>(
              () => AccessCubit(
                getMyAccess: GetMyAccessUseCase(_NoopAccessRepository()),
              )..load(),
            );
            sl.registerFactory<CurrencyOptionsCubit>(
              () => _StaticCurrencyOptionsCubit(sl<AccessCubit>()),
            );
            sl.registerFactory<LatestRatesCubit>(
              () =>
                  LatestRatesCubit(GetLatestApprovedExchangeRatesUseCase(repo)),
            );
            sl.registerFactory<ExchangeRatesListCubit>(
              () => ExchangeRatesListCubit(
                getRates: GetExchangeRatesUseCase(repo),
                setApproval: SetExchangeRateApprovalUseCase(repo),
                flashMessages: sl(),
              ),
            );
            addTearDown(() => sl.reset());
            await pumpScreenMatrix(
              tester,
              width: width,
              direction: direction,
              dark: dark,
              home: BlocProvider<AccessCubit>(
                create: (_) => AccessCubit(
                  getMyAccess: GetMyAccessUseCase(_NoopAccessRepository()),
                )..load(),
                child: const Scaffold(body: ExchangeRatesScreen()),
              ),
            );
            expect(find.byType(ExchangeRatesScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

class _VoucherAccess extends _NoopAccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(
      userId: 'user',
      username: 'user',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {Permission('finance.payments')},
      branches: [
        AccessBranch(
          id: 1,
          name: longName,
          code: 'A',
          canOperate: true,
          canView: true,
        ),
      ],
      warehouses: [],
      posTerminals: [],
    ),
  );
}
