import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements CashboxesRepository {}
class _Access extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}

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
  });
  tearDown(() async {
    await access.close();
    await sl.unregister<AppSettingsManager>();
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
                        body: CrudListScreen<
                          CashboxCurrency, CashboxQuery, CashboxCurrenciesCubit,
                          PagedMutationKind
                        >(
                          config: cashboxCurrenciesListConfig(
                            _cashbox,
                            () => CashboxCurrenciesCubit(
                              repository, grants, messages, _cashbox,
                            ),
                            () {},
                            canWrite: false,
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
