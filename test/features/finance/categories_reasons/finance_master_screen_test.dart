import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';
import '../../../helpers/localized_app.dart';

class _Repository extends Mock implements FinanceMasterRepository {}
class _AccessRepository extends Mock implements AccessRepository {}
class _Settings extends Mock implements AppSettingsManager {}

void main() {
  late _Repository repository;
  late AccessCubit access;
  late _AccessRepository accessRepository;
  const row = FinanceMasterRow(
    id: 1,
    kind: FinanceMasterKind.expenseCategory,
    name: 'Office supplies',
    code: 'OFFICE',
    active: true,
  );

  setUp(() async {
    registerFallbackValue(const FinanceMasterQuery());
    repository = _Repository();
    sl.registerSingleton<FinanceMasterRepository>(repository);
    accessRepository = _AccessRepository();
    when(accessRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'finance-viewer',
        username: 'finance-viewer',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {Permissions.finance.view},
        branches: [],
        warehouses: [],
        posTerminals: [],
      ),
    ));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepository));
    await access.load();
    when(() => repository.page(any())).thenAnswer((invocation) async {
      final query = invocation.positionalArguments.single as FinanceMasterQuery;
      return Right(PaginatedResult(
        items: [row],
        totalCount: 1,
        currentPage: query.page,
        totalPages: 1,
      ));
    });
  });

  tearDown(() async {
    await access.close();
    if (sl.isRegistered<FinanceMasterRepository>()) {
      await sl.unregister<FinanceMasterRepository>();
    }
    if (sl.isRegistered<AppSettingsManager>()) {
      await sl.unregister<AppSettingsManager>();
    }
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final brightness in Brightness.values) {
        testWidgets('finance categories/reasons $width $direction $brightness',
            (tester) async {
          setScreenSize(tester, Size(width, 900));
          final locale = direction == TextDirection.rtl
              ? const Locale('ar') : const Locale('en');
          useTranslations(locale);
          final settings = _Settings();
          when(() => settings.getViewMode(any(),
            deviceClass: any(named: 'deviceClass'),
          )).thenAnswer((_) async => null);
          sl.registerSingleton<AppSettingsManager>(settings);
          await tester.pumpWidget(buildTestApp(
            home: BlocProvider.value(
              value: access,
              child: Scaffold(body: FinanceMasterPage(
                createCubit: () => FinanceMasterCubit(
                  repository, access, FlashMessages(),
                ),
              )),
            ),
            locale: locale,
            direction: direction,
            theme: brightness == Brightness.dark
                ? AppTheme.dark()
                : AppTheme.light(),
          ));
          await tester.pumpAndSettle();
          expect(find.text('Office supplies'), findsWidgets);
          expect(find.byType(Scaffold), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }

  testWidgets('kind tabs update title, add action, search and query',
      (tester) async {
    useTranslations(const Locale('en'));
    final managerRepository = _AccessRepository();
    when(managerRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'finance-manager',
        username: 'finance-manager',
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

    final settings = _Settings();
    when(() => settings.getViewMode(
      any(),
      deviceClass: any(named: 'deviceClass'),
    )).thenAnswer((_) async => null);
    sl.registerSingleton<AppSettingsManager>(settings);

    final created = <FinanceMasterCubit>[];
    final router = GoRouter(
      initialLocation: FinanceMasterRoutes.categoriesReasons.path,
      routes: [
        GoRoute(
          path: FinanceMasterRoutes.categoriesReasons.path,
          builder: (_, state) {
            final kind =
                state.uri.queryParameters['kind'] == 'payment_reason'
                ? FinanceMasterKind.paymentReason
                : FinanceMasterKind.expenseCategory;
            final search = state.uri.queryParameters['search'] ?? '';
            return BlocProvider.value(
              value: manager,
              child: Scaffold(
                body: FinanceMasterPage(
                  initialKind: kind,
                  initialSearch: search,
                  createCubit: () {
                    final cubit = FinanceMasterCubit(
                      repository,
                      manager,
                      FlashMessages(),
                      initialKind: kind,
                      initialSearch: search,
                    );
                    created.add(cubit);
                    return cubit;
                  },
                ),
              ),
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(buildTestApp(
      router: router,
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));
    await tester.pumpAndSettle();

    expect(find.text(FinanceMasterKeys.addCategory.en), findsOneWidget);
    expect(find.text(FinanceMasterKeys.expenseCategories.en), findsWidgets);
    final searchField = find.byType(TextFormField).first;
    await tester.enterText(searchField, 'Office');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    final reasonTab = find.descendant(
      of: find.byType(AppTabs),
      matching: find.text(FinanceMasterKeys.paymentReasons.en),
    );
    await tester.tap(reasonTab);
    await tester.pumpAndSettle();

    expect(created, hasLength(1));
    expect(router.routeInformationProvider.value.uri.path,
        FinanceMasterRoutes.categoriesReasons.path);
    expect(created.last.state.query.kind, FinanceMasterKind.paymentReason);
    expect(created.last.state.query.search, 'Office');
    expect(find.text(FinanceMasterKeys.addReason.en), findsOneWidget);
    expect(
      find.text(FinanceMasterKeys.paymentReasons.en),
      findsWidgets,
    );
    await tester.ensureVisible(find.byTooltip(CatalogUiKeys.moreActions.en));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(CatalogUiKeys.moreActions.en));
    await tester.pumpAndSettle();
    expect(
      find.text(FinanceMasterKeys.deleteUnavailable.en),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    await manager.close();
  });

}
