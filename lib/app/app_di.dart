import 'package:accounting_software/app/features/admin/audit/data/audit_remote.dart';
import 'package:accounting_software/app/features/admin/audit/domain/audit.dart';
import 'package:accounting_software/app/features/finance/cash_counts/data/cash_remote.dart';
import 'package:accounting_software/app/features/finance/cash_counts/domain/cash.dart';
import 'package:accounting_software/app/features/home/di/home_di.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/admin/data/admin_repository_impl.dart';
import 'package:accounting_software/app/features/admin/domain/admin_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/di/transfers_di.dart';
import 'package:accounting_software/app/features/purchasing/returns/di/returns_di.dart';
import 'package:accounting_software/app/features/accounting/di/accounting_di.dart';
import 'package:accounting_software/app/features/sales/di/sales_di.dart';
import 'package:accounting_software/app/features/pos/di/pos_di.dart';
import 'package:accounting_software/app/features/sales_portal/di/portal_di.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart'
    show posUuid;
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/payments/di/payment_vouchers_di.dart';
import 'package:accounting_software/app/features/inventory/di/inventory_di.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/di/reorder_di.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/purchase_quick_create.dart';
import 'package:accounting_software/app/purchase_quick_create_impl.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/product_task_launcher_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_cost_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/core/access/di/access_di.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/quick_create/app_quick_create_launcher.dart';
import 'package:accounting_software/app/routing/app_go_router.dart';
import 'package:accounting_software/app/core/platform/image_picker/file_picker_image_picker.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/features/auth/data/auth_endpoints.dart';
import 'package:accounting_software/app/features/auth/di/auth_di.dart';
import 'package:accounting_software/app/features/catalog/di/catalog_di.dart';
import 'package:accounting_software/app/features/print_templates/di/print_templates_di.dart';
import 'package:accounting_software/app/features/pricing/di/pricing_di.dart';
import 'package:accounting_software/app/features/purchasing/invoices/di/purchase_invoices_di.dart';
import 'package:accounting_software/app/features/costs/di/costs_di.dart';
import 'package:accounting_software/app/features/costs/data/opening_cost_policy_remote.dart';
import 'package:accounting_software/app/features/finance/currencies/di/currencies_di.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/di/exchange_rates_di.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/session/session_cubit.dart';
import 'package:accounting_software/app/features/on_boarding/di/on_boarding_di.dart';
import 'package:accounting_software/app/features/splash/di/splash_di.dart';
import 'package:accounting_software/app/features/system_settings/di/system_settings_di.dart';
import 'package:accounting_software/app/features/org/di/org_di.dart';
import 'package:accounting_software/app/features/parties/di/parties_di.dart';
import 'package:accounting_software/app/features/finance/banks/di/banks_di.dart';
import 'package:accounting_software/app/features/finance/cashboxes/di/cashboxes_di.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/di/financial_accounts_di.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/di/finance_master_di.dart';
import 'package:accounting_software/app/features/finance/balances/di/balances_di.dart';
import 'package:accounting_software/app/features/finance/expenses/di/expenses_di.dart';
import 'package:accounting_software/app/features/finance/revaluation/di/revaluation_di.dart';

import 'package:accounting_software/app/features/finance/opening_balances/di/opening_di.dart';
import 'package:accounting_software/app/features/finance/opening_balances/data/opening_remote.dart';

/// Composition root: infrastructure first, then core access and features.
Future<void> initServiceLocator() async {
  await initCoreDI(refreshEndpoint: AuthEndpoints.token);
  initAccessDI();
  initHomeDI();
  sl.registerLazySingleton<AuditRepository>(
    () => AuditRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CashCountRepository>(
    () => CashRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(sl<IApiClient>()),
  );
  initPrintTemplatesDI();
  await initAuthStorage();
  initAuthDI();
  sl.registerLazySingleton<ImagePickerPort>(
    () => const FilePickerImagePicker(),
  );
  initCatalogDI();
  initCurrenciesDI();
  initExchangeRatesDI();
  initSystemSettingsDI();
  initOrgDI(
    newPosRequest: posUuid,
    posCashboxes: (branch, search, page) async {
      final result = await sl<CashboxesRepository>().cashboxes(
        CashboxQuery(
          branchId: branch,
          active: true,
          search: search,
          page: page,
        ),
      );
      return result.map(
        (data) => PaginatedResult(
          items: [
            for (final box in data.items)
              OrgPosReference(box.id, box.draft.name, box.draft.code),
          ],
          totalCount: data.totalCount,
          currentPage: data.currentPage,
          totalPages: data.totalPages,
          totalIsExact: data.totalIsExact,
        ),
      );
    },
  );
  initPartiesDI();
  initBanksDI();
  initCashboxesDI();
  initFinancialAccountsDI();
  initFinanceMasterDI();
  initAccountingDI();
  initPaymentVouchersDI();
  initTransfersDI();
  initBalancesDI();
  initExpensesDI();
  initRevaluationDI();
  sl.registerLazySingleton<OpeningCostPolicyRequest>(
    () => OpeningCostPolicyRemote(sl<IApiClient>()).set,
  );
  initOpeningBalancesDI();
  initPosDI();
  initPortalDI();
  initSalesDI();
  initInventoryDI();
  initReorderDI();
  sl.registerLazySingleton<PurchaseProposalLauncher>(
    () => (context, proposal) async {
      await context.push(PurchaseInvoicesRoutes.create.path, extra: proposal);
    },
  );
  initPurchaseInvoicesDI();
  initReturnsDI();
  initPricingDI();
  initCostsDI();
  sl.registerLazySingleton<AccountingCostOperations>(
    () => sl<CostsRepository>(),
  );
  sl.registerLazySingleton<PurchaseQuickCreate>(
    () => const PurchaseQuickCreateImpl(),
  );
  sl.registerLazySingleton<ProductTaskLauncher>(
    () => ProductTaskLauncherImpl(
      access: sl<AccessCubit>(),
      registry: sl<ProductModuleRegistry>(),
      contextRepository: sl<ProductContextRepository>(),
    ),
  );
  registerProductCostModule(
    sl<ProductModuleRegistry>(),
    sl<AccountingCostOperations>(),
  );
  sl.registerLazySingleton<QuickCreateLauncher>(
    () => AppQuickCreateLauncher(
      contextProvider: () =>
          AppRouter.router.routerDelegate.navigatorKey.currentContext,
    ),
  );
  initOnBoardingDI();
  initSplashDI(checkSession: sl<SessionCubit>().checkAuthentication);
}
