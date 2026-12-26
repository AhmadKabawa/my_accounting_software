import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements FinancialAccountsRepository {}

class _Access extends Mock implements AccessRepository {}

class _Settings extends Mock implements AppSettingsManager {}

const _source = FinancialSource(
  id: 2,
  type: FinancialAccountType.cash,
  name: 'Till',
  currencyId: 2,
  branchId: 3,
);
const _draft = FinancialAccountDraft(name: 'Test account', source: _source);
const _row = FinancialAccount(id: 1, draft: _draft, active: true);

void main() {
  late _Repository repository;
  late _Access accessRepo;
  late AccessCubit access;

  setUp(() {
    registerFallbackValue(const FinancialAccountQuery());
    repository = _Repository();
    accessRepo = _Access();
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    sl.registerFactory<FinancialAccountStatsCubit>(
      () => FinancialAccountStatsCubit(
        repository,
        FinancialAccountAccess(access),
      ),
    );
    when(() => repository.accounts(any())).thenAnswer(
      (_) async => Right(
        PaginatedResult(
          items: [_row],
          totalCount: 1,
          currentPage: 1,
          totalPages: 1,
        ),
      ),
    );
    when(() => repository.balances(any())).thenAnswer(
      (_) async => Right([
        FinancialAccountBalance(
          accountId: 1,
          balance: Money.parse('12.34', 2),
          currencyCode: 'USD',
          totalIn: Money.parse('12.34', 2),
          totalOut: Money.parse('0', 2),
        ),
      ]),
    );
  });
  tearDown(() async {
    await sl.unregister<FinancialAccountStatsCubit>();
    await access.close();
  });

  Future<void> grant(Set<Permission> permissions) async {
    when(accessRepo.getMyAccess).thenAnswer(
      (_) async => Right(
        AccessSnapshot(
          userId: 'u',
          username: 'u',
          email: null,
          isSuperAdmin: false,
          roles: [],
          permissions: permissions,
          branches: const [
            AccessBranch(
              id: 3,
              code: 'B',
              name: 'B',
              canView: true,
              canOperate: false,
            ),
          ],
          warehouses: [],
          posTerminals: [],
        ),
      ),
    );
    await access.load();
  }

  test(
    'no financial balance read without financial transaction permission',
    () async {
      await grant({Permissions.finance.manage});
      final cubit = FinancialAccountsCubit(
        repository,
        FinancialAccountAccess(access),
        FlashMessages(),
      );
      await cubit.load();
      expect(cubit.state.result?.items.single.balance, isNull);
      verifyNever(() => repository.balances(any()));
      final result = await cubit.save(_draft);
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<PermissionFailure>(),
      );
      await cubit.close();
    },
  );

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('financial accounts $width $direction $brightness', (
          tester,
        ) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          useTranslations(locale);
          final settings = _Settings();
          when(
            () => settings.getViewMode(
              any(),
              deviceClass: any(named: 'deviceClass'),
            ),
          ).thenAnswer((_) async => null);
          sl.registerSingleton<AppSettingsManager>(settings);
          addTearDown(() => sl.unregister<AppSettingsManager>());
          await grant({Permissions.finance.view});
          await tester.pumpWidget(
            buildTestApp(
              home: BlocProvider.value(
                value: access,
                child: Scaffold(
                  body: FinancialAccountsPage(
                    createCubit: () => FinancialAccountsCubit(
                      repository,
                      FinancialAccountAccess(access),
                      FlashMessages(),
                    ),
                  ),
                ),
              ),
              locale: locale,
              direction: direction,
              theme: brightness == Brightness.dark
                  ? AppTheme.dark()
                  : AppTheme.light(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(_row.draft.name), findsWidgets);
          expect(
            find.text(
              AmountFormatter.format(
                Money.parse('12.34', 2),
                currency: const CurrencyDisplay(
                  currencyId: 2,
                  decimalPlaces: 2,
                  label: 'USD',
                ),
              ),
            ),
            findsWidgets,
          );
          final key = FinancialAccountKeys.add;
          expect(
            find.text(direction == TextDirection.rtl ? key.ar : key.en),
            findsNothing,
          );
          expect(find.byType(Scaffold), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
