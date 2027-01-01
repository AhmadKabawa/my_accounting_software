import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_lock.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_cart_go_routes.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_go_routes.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/routing/sales_portal_routes.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/routing/finance_insights.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';
import 'package:accounting_software/app/features/admin/domain/admin_models.dart';
import 'package:accounting_software/app/features/admin/presentation/admin_account_link.dart';
import 'package:accounting_software/app/features/admin/domain/admin_repository.dart';
import 'package:accounting_software/app/features/admin/presentation/routing/admin_go_routes.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/reports/data/reports_repository_impl.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_page.dart';
import 'package:accounting_software/app/features/reports/presentation/routing/reports_routes.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_page.dart';
import 'package:accounting_software/app/features/inventory/damaged/domain/damaged_stock_repository.dart';
import 'package:accounting_software/app/features/inventory/damaged/domain/damaged_stock.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_go_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_go_routes.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_workspace_page.dart';
import 'package:accounting_software/app/features/pos/domain/pos_shift_read_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_portal_repository.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_expenses_page.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_history_page.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_shift_history_detail_page.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/data/pos_expense_remote.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/pos_expense_editor.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_shift_messages.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/data/transfer_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_query.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_document_page.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_list_page.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/reorder_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_page.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_list_page.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_document_page.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_page.dart';
import 'package:accounting_software/app/features/inventory/presentation/stock_dashboard_screen.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_go_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_go_routes.dart';
import 'package:accounting_software/app/features/print_templates/presentation/routing/print_templates_routes.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_settings_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_templates_management_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/print_template_editor_screen.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/routing/go_router_refresh_stream.dart';
import 'package:accounting_software/app/core/routing/route_transitions.dart';
import 'package:accounting_software/app/routing/not_found_screen.dart';
import 'package:accounting_software/app/routing/route_guards.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/routing/app_router_observer.dart';
import 'package:accounting_software/app/features/auth/domain/session/session_gate.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_go_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_go_routes.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_go_routes.dart';
import 'package:accounting_software/app/features/splash/presentation/routing/splash_go_routes.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/routing/on_boarding_go_routes.dart';
import 'package:accounting_software/app/features/auth/presentation/routing/auth_go_routes.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_go_routes.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_go_routes.dart';
import 'package:accounting_software/app/features/profile/presentation/routing/profile_go_routes.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/session/session_cubit.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/profile/profile_cubit.dart';
import 'package:accounting_software/app/features/profile/presentation/pages/profile_screen.dart';
import 'package:accounting_software/app/routing/route_registry.dart';
import 'package:accounting_software/app/features/profile/presentation/routing/profile_routes.dart';
import 'package:accounting_software/app/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:accounting_software/app/features/splash/presentation/cubit/splash_state.dart';
import 'package:accounting_software/app/features/splash/presentation/routing/splash_routes.dart';
import 'package:accounting_software/app/shell/app_shell.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/auth/presentation/localization/auth_keys.dart';
import 'package:accounting_software/app/features/profile/presentation/localization/profile_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_go_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_go_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/display_preferences_cubit.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/display_preferences.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'money_display_batch_remote.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/display_currency_switch.dart';
import 'package:accounting_software/app/features/org/presentation/org_go_routes.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_go_routes.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_go_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_go_routes.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_go_routes.dart';

AppMoneyDisplayMode? _moneyMode(MoneyDisplayMode? mode) => switch (mode) {
  MoneyDisplayMode.primaryOnly => AppMoneyDisplayMode.primaryOnly,
  MoneyDisplayMode.primaryWithTooltip => AppMoneyDisplayMode.primaryWithTooltip,
  MoneyDisplayMode.both => AppMoneyDisplayMode.both,
  null => null,
};

AppMoneyBatchPreferences? _moneyPreferences(
  DisplayPreferences? value,
  int? branchId,
) => value == null
    ? null
    : (
        primary: value.primary,
        secondary: value.secondary,
        branchId: branchId,
        mode: _moneyMode(value.displayMode)!,
      );

AppMenuEntry buildSignOutMenuEntry({
  required Future<bool> Function() signOut,
}) => AppMenuEntry(
  label: AuthKeys.signOut,
  icon: AppIcons.logout,
  requiresUnsavedChangesCheck: true,
  onSelected: () {},
  onSelectedGuardedAsync: signOut,
);

class AppRouter {
  /// The router sees the session only through its contract.
  static final SessionGate session = sl<SessionGate>();
  static final AppSettingsManager settings = sl<AppSettingsManager>();
  static final UnsavedChangesGuard unsavedChangesGuard = UnsavedChangesGuard();
  static final SplashCubit splashCubit = sl<SplashCubit>();
  static final AccessCubit accessCubit = sl<AccessCubit>();

  static final portalLock = PortalLock(
    accessCubit,
    () => sl<SessionCubit>().signOutWithResult(),
    () => router.go(PortalRoutes.catalog.path),
  );

  static final GoRouter router = GoRouter(
    initialLocation: SplashRoutes.splash.path,

    routes: _buildRoutes(),
    redirect: _redirect,
    observers: [MyNavObserver()],

    refreshListenable: GoRouterRefreshStream([
      session.changes,
      splashCubit.stream,
      accessCubit.stream, // أعد تقييم حراس الصلاحيات عند تغيّر الدور
    ]),
    errorPageBuilder: (context, state) {
      return RouteTransitions.fade(
        context,
        state,
        NotFoundScreen(location: state.uri.toString()),
      );
    },
  );

  static List<RouteBase> _buildRoutes() {
    return [
      ...buildSplashGoRoutes(splashCubit: splashCubit),
      ...buildOnBoardingGoRoutes(),
      ...buildAuthGoRoutes(accessCubit: accessCubit),
      ...buildAccessGoRoutes(),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          if (OrgAccess(accessCubit).hasStandaloneDestination(state.uri.path)) {
            return FlashMessageListener(
              child: Scaffold(body: SafeArea(child: navigationShell)),
            );
          }
          return BlocProvider(
            create: (_) {
              final cubit = sl<DisplayPreferencesCubit>();
              if (accessCubit.state.isReady) cubit.load();
              return cubit;
            },
            child: BlocListener<AccessCubit, AccessState>(
              bloc: accessCubit,
              listenWhen: (previous, current) =>
                  previous.isReady != current.isReady ||
                  previous.selectedBranchId != current.selectedBranchId,
              listener: (context, access) =>
                  context.read<DisplayPreferencesCubit>().selectScope(
                    ready: access.isReady,
                    branch: access.selectedBranchId,
                  ),
              child:
                  BlocBuilder<DisplayPreferencesCubit, DisplayPreferencesState>(
                    builder: (context, preferences) =>
                        AppMoneyDisplayPreferences(
                          preferences: _moneyPreferences(
                            preferences.effectiveDisplay,
                            accessCubit.state.selectedBranchId,
                          ),
                          load: loadMoneyDisplayBatch,
                          child: AppShell(
                            navigationShell: navigationShell,
                            supportsCollapsibleSidebar:
                                PlatformCapabilities.supportsCollapsibleSidebar,
                            settingsManager: settings,
                            unsavedChangesGuard: unsavedChangesGuard,
                            displayCurrencyAction:
                                const DisplayCurrencySwitch(),
                            userMenuEntries: [
                              AppMenuEntry(
                                label: ProfileKeys.title,
                                icon: AppIcons.person,
                                onSelected: () =>
                                    context.go(ProfileRoutes.profile.path),
                              ),
                              buildSignOutMenuEntry(
                                signOut: sl<SessionCubit>().signOutWithResult,
                              ),
                            ],
                          ),
                        ),
                  ),
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: buildHomeGoRoutes(
              registeredRoutes: registeredRoutes,
              planner: dashboardWithFinance,
              repository: () => sl<DashboardRepository>(),
            ),
          ),
          StatefulShellBranch(
            initialLocation: CatalogRoutes.hub.path,
            routes: buildCatalogRoutes(
              accessCubit: accessCubit,
              isAuthenticated: () => session.current is SessionAuthenticated,
            ),
          ),
          StatefulShellBranch(
            initialLocation: '/pricing',
            routes: buildPricingGoRoutes(),
          ),
          StatefulShellBranch(
            initialLocation: '/parties',
            routes: buildPartiesGoRoutes(
              accessCubit: accessCubit,
              ownerAccountLink: (id) => !accessCubit.can(AdminRoutes.permission)
                  ? null
                  : AdminAccountLink(
                      access: accessCubit,
                      partyId: id,
                      source: AdminPartySource.owner,
                    ),
            ),
          ),
          StatefulShellBranch(
            initialLocation: '/purchasing',
            routes: [
              ...buildPurchaseInvoicesGoRoutes(
                displayModeOf: (context) => context.select(
                  (DisplayPreferencesCubit cubit) =>
                      _moneyMode(cubit.state.saved?.displayMode),
                ),
              ),
              ...ReturnsRoutes.build(accessCubit),
            ],
          ),
          StatefulShellBranch(
            initialLocation: '/finance',
            routes: [
              ...buildBanksGoRoutes(accessCubit: accessCubit),
              ...buildCashboxesGoRoutes(accessCubit: accessCubit),
              ...buildFinancialAccountsGoRoutes(accessCubit: accessCubit),
              ...buildFinanceGoRoutes(overview: financeLanding),
              ...buildAccountingGoRoutes(),
              GoRoute(
                path: ReportsRoutes.center.path,
                name: ReportsRoutes.center.name,
                builder: (_, _) => ReportsPage(
                  access: accessCubit,
                  createCubit: (scope, branch) => ReportsCubit(
                    ReportsRepositoryImpl(sl<IApiClient>()),
                    accessCubit,
                    scope,
                    branch,
                    sl<FlashMessages>(),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            initialLocation: '/organization',
            routes: [
              ...buildOrgGoRoutes(accessCubit: accessCubit),
              ...buildCurrenciesGoRoutes(),
              ...buildExchangeRatesGoRoutes(),
            ],
          ),
          StatefulShellBranch(
            initialLocation: '/settings',
            routes: [
              ...buildSystemSettingsGoRoutes(accessCubit: accessCubit),
              ...buildAdminGoRoutes(
                access: accessCubit,
                repository: () => sl<AdminRepository>(),
                flash: () => sl<FlashMessages>(),
              ),
              GoRoute(
                path: PrintRoutes.settings.path,
                name: PrintRoutes.settings.name,
                builder: (_, _) => BlocProvider<PrinterSettingsCubit>(
                  create: (_) => sl<PrinterSettingsCubit>()..load(),
                  child: const PrintSettingsScreen(),
                ),
              ),
              GoRoute(
                path: PrintRoutes.templates.path,
                name: PrintRoutes.templates.name,
                builder: (_, _) => BlocProvider<AccessCubit>.value(
                  value: accessCubit,
                  child: const PrintTemplatesManagementScreen(),
                ),
              ),
              GoRoute(
                path: PrintRoutes.editor.path,
                name: PrintRoutes.editor.name,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<AccessCubit>.value(value: accessCubit),
                    BlocProvider<PrintTemplatesListCubit>(
                      create: (_) => sl<PrintTemplatesListCubit>(),
                    ),
                  ],
                  child: Builder(
                    builder: (context) => PrintTemplateEditorScreen(
                      templateId: state.pathParameters['id']!,
                      duplicate: state.uri.queryParameters['duplicate'] == '1',
                      cubit: context.read<PrintTemplatesListCubit>(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: buildProfileGoRoutes(
              buildPage: () => MultiBlocProvider(
                providers: [
                  BlocProvider<SessionCubit>.value(value: sl<SessionCubit>()),
                  BlocProvider<ProfileCubit>(create: (_) => sl<ProfileCubit>()),
                ],
                child: const ProfileScreen(),
              ),
            ),
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: InventoryRoutes.overview.path,
                name: InventoryRoutes.overview.name,
                builder: (_, state) => StockDashboard(
                  repository: sl<StockReader>(),
                  access: accessCubit,
                  uri: state.uri,
                ),
              ),
              GoRoute(
                path: InventoryRoutes.balances.path,
                name: InventoryRoutes.balances.name,
                builder: (_, state) => InventoryPage(
                  warehouse: int.tryParse(
                    state.uri.queryParameters['warehouse'] ?? '',
                  ),
                  product: int.tryParse(
                    state.uri.queryParameters['product'] ?? '',
                  ),
                  repository: sl<InventoryRepository>(),
                  flashMessages: sl<FlashMessages>(),
                  access: accessCubit,
                ),
              ),
              GoRoute(
                path: InventoryRoutes.damaged.path,
                name: InventoryRoutes.damaged.name,
                builder: (_, state) => DamagedPage(
                  repository: sl<DamagedStockRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                  query: DamagedQuery.fromUri(state.uri.queryParameters),
                ),
              ),
              GoRoute(
                path: InventoryRoutes.adjustments.path,
                name: InventoryRoutes.adjustments.name,
                builder: (_, _) => CountListPage(
                  repository: sl<CountRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                ),
              ),
              GoRoute(
                path: ReorderRoutes.list.path,
                name: ReorderRoutes.list.name,
                onExit: (context, state) async {
                  final scope = UnsavedChangesGuardScope.maybeOf(context);
                  if (scope == null) return true;
                  final allowed = await scope.guard.confirmBranch(
                    scope.activeBranchIndex,
                  );
                  if (!allowed || !context.mounted) return false;
                  scope.guard.discardBranch(scope.activeBranchIndex);
                  return true;
                },
                builder: (_, state) => ReorderPage(
                  repository: sl<ReorderRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                  launcher: sl<PurchaseProposalLauncher>(),
                  contextWarehouse: int.tryParse(
                    state.uri.queryParameters['warehouse'] ?? '',
                  ),
                  contextProduct: int.tryParse(
                    state.uri.queryParameters['product'] ?? '',
                  ),
                ),
              ),
              GoRoute(
                path: InventoryRoutes.newAdjustment.path,
                name: InventoryRoutes.newAdjustment.name,
                onExit: (context, state) async {
                  final scope = UnsavedChangesGuardScope.maybeOf(context);
                  if (scope == null) return true;
                  final allowed = await scope.guard.confirmBranch(
                    scope.activeBranchIndex,
                  );
                  if (!allowed || !context.mounted) return false;
                  scope.guard.discardBranch(scope.activeBranchIndex);
                  return true;
                },
                builder: (_, state) => CountDocumentPage.fromCreateRoute(
                  state,
                  repository: sl<CountRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                ),
              ),
              GoRoute(
                path: InventoryRoutes.adjustment.path,
                name: InventoryRoutes.adjustment.name,
                onExit: (context, state) async {
                  final scope = UnsavedChangesGuardScope.maybeOf(context);
                  if (scope == null) return true;
                  final allowed = await scope.guard.confirmBranch(
                    scope.activeBranchIndex,
                  );
                  if (!allowed || !context.mounted) return false;
                  scope.guard.discardBranch(scope.activeBranchIndex);
                  return true;
                },
                builder: (_, state) => CountDocumentPage(
                  repository: sl<CountRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                  id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
                ),
              ),
              GoRoute(
                path: InventoryRoutes.transfers.path,
                name: InventoryRoutes.transfers.name,
                builder: (_, state) => TransferListPage(
                  repository: sl<TransferRepository>(),
                  access: accessCubit,
                  messages: sl<FlashMessages>(),
                  query: TransferQuery.fromUri(state.uri.queryParameters),
                ),
              ),
              GoRoute(
                path: InventoryRoutes.newTransfer.path,
                name: InventoryRoutes.newTransfer.name,
                onExit: (context, state) async {
                  final scope = UnsavedChangesGuardScope.maybeOf(context);
                  if (scope == null) return true;
                  final allowed = await scope.guard.confirmBranch(
                    scope.activeBranchIndex,
                  );
                  if (!allowed || !context.mounted) return false;
                  scope.guard.discardBranch(scope.activeBranchIndex);
                  return true;
                },
                builder: (_, state) => TransferDocumentPage(
                  repository: sl<TransferRepository>(),
                  access: accessCubit,
                  from: int.tryParse(state.uri.queryParameters['from'] ?? ''),
                  variant: int.tryParse(
                    state.uri.queryParameters['variant'] ?? '',
                  ),
                ),
              ),
              GoRoute(
                path: InventoryRoutes.transfer.path,
                name: InventoryRoutes.transfer.name,
                onExit: (context, state) async {
                  final scope = UnsavedChangesGuardScope.maybeOf(context);
                  if (scope == null) return true;
                  final allowed = await scope.guard.confirmBranch(
                    scope.activeBranchIndex,
                  );
                  if (!allowed || !context.mounted) return false;
                  scope.guard.discardBranch(scope.activeBranchIndex);
                  return true;
                },
                builder: (_, state) => TransferDocumentPage(
                  repository: sl<TransferRepository>(),
                  access: accessCubit,
                  id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
                  edit: state.uri.queryParameters['edit'] == 'true',
                ),
              ),
              GoRoute(
                path: InventoryRoutes.history.path,
                name: InventoryRoutes.history.name,
                builder: (_, state) => InventoryPage(
                  warehouse: int.tryParse(
                    state.uri.queryParameters['warehouse'] ?? '',
                  ),
                  repository: sl<InventoryRepository>(),
                  flashMessages: sl<FlashMessages>(),
                  access: accessCubit,
                  variant:
                      int.tryParse(state.pathParameters['variantId'] ?? '') ??
                      -1,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              for (final route in [PosRoutes.home, PosRoutes.sale])
                GoRoute(
                  path: route.path,
                  name: route.name,
                  redirect: (_, _) {
                    if (!accessCubit.state.isReady ||
                        accessCubit.canAny(const [
                          Permission('pos.session'),
                          Permission('pos.manage'),
                        ]))
                      return null;
                    if (route == PosRoutes.home &&
                        accessCubit.can(PosRoutes.historyRead)) {
                      return PosRoutes.history.path;
                    }
                    return AccessRoutes.denied.path;
                  },
                  builder: (_, _) => PosWorkspacePage(
                    createController: () => sl<PosController>()
                      ..portal = sl<PosPortalRepository>()
                      ..floorMessages = sl<FlashMessages>(),
                    scanService: sl<ScanService>(),
                    printer: sl<PrintDocumentService>(),
                    saleRoute: route == PosRoutes.sale,
                    checkExpense: (session) async {
                      final result = await PosExpenseRemote(
                        sl<ExpensesRepository>().api,
                      ).context(session);
                      return result.fold(
                        (failure) =>
                            localizeExpenseShiftFailure(failure).messageKey,
                        (_) => null,
                      );
                    },
                    onAddExpense: (context, session) => launchPosExpenseEditor(
                      context,
                      access: accessCubit,
                      repository: sl<ExpensesRepository>(),
                      receipts: sl<ExpenseReceipts>(),
                      session: session,
                    ),
                  ),
                ),
              GoRoute(
                path: PosRoutes.history.path,
                name: PosRoutes.history.name,
                redirect: (_, _) =>
                    accessCubit.state.isReady &&
                        !accessCubit.can(PosRoutes.historyRead)
                    ? AccessRoutes.denied.path
                    : null,
                builder: (_, state) => PosShiftHistoryPage(
                  key: state.pageKey,
                  repository: sl<PosShiftReadRepository>(),
                  messages: sl<FlashMessages>(),
                  fromSale: state.extra == PosRoutes.sale.path,
                ),
                routes: [
                  GoRoute(
                    path: ':id',
                    name: PosRoutes.historyDetail.name,
                    builder: (_, state) => PosShiftHistoryDetailPage(
                      key: state.pageKey,
                      session: int.tryParse(state.pathParameters['id'] ?? ''),
                      repository: sl<PosShiftReadRepository>(),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: PosRoutes.shiftExpenses.path,
                name: PosRoutes.shiftExpenses.name,
                redirect: (_, _) =>
                    accessCubit.state.isReady &&
                        !accessCubit.can(const Permission('finance.expenses'))
                    ? AccessRoutes.denied.path
                    : null,
                builder: (_, state) => PosShiftExpensesPage(
                  key: state.pageKey,
                  session: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                  repository: sl<PosShiftReadRepository>(),
                  messages: sl<FlashMessages>(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(routes: buildSalesGoRoutes(accessCubit)),
          StatefulShellBranch(routes: [
            buildPortalBranch(accessCubit, buildPortalRoutes(accessCubit, enter: portalLock.enter)),
          ]),
        ],
      ),
    ];
  }

  static Future<String?> _redirect(
    BuildContext context,
    GoRouterState state,
  ) async {
    final redirect = resolveRedirect(
      location: state.uri.path,
      splashDone: splashCubit.state is SplashDone,
      onboarded: await settings.isOnboarded(),
      session: session.current,
      mustChangePassword:
          session.current is SessionAuthenticated &&
          (session.current as SessionAuthenticated).mustChangePassword,
      branchSelectionRequired: accessCubit.state.needsBranchSelection,
    );
    if (session.current is SessionAuthenticated &&
        (redirect == HomeRoutes.home.path ||
            (redirect == null && state.uri.path == HomeRoutes.home.path)) &&
        PortalRoutes.onlyPortal(accessCubit.state)) {
      return PortalRoutes.catalog.path;
    }
    return redirect;
  }
}
