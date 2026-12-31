import 'package:flutter/widgets.dart' show WidgetBuilder;
import 'package:accounting_software/app/features/finance/cash_counts/presentation/cash_list_page.dart';
import 'package:accounting_software/app/features/finance/cash_counts/domain/cash.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_page.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/prefs_storage_service.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_repository.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_lookups.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustments_page.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_detail_page.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_page.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_repository.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_documents_repository.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_editor_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_page.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';

import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/data/deferred_expense_remote.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart';

import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation_repository.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_page.dart';

import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';

import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_page.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_detail_page.dart';

import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_page.dart';

import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_repository.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_page.dart';

List<RouteBase> buildFinanceGoRoutes({WidgetBuilder? overview}) => [
  GoRoute(
    path: FinanceRoutes.transfers.path,
    name: FinanceRoutes.transfers.name,
    pageBuilder: (_, state) =>
        NoTransitionPage(key: state.pageKey, child: const TransferListPage()),
  ),
  GoRoute(
    path: FinanceRoutes.transferDetail.path,
    name: FinanceRoutes.transferDetail.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: TransferListPage(
        id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
      ),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.balanceAdjustments.path,
    name: FinanceRoutes.balanceAdjustments.name,
    builder: (_, _) => AdjustmentsPage(
      access: sl<AccessCubit>(),
      repository: AdjustmentRepository(sl<IApiClient>()),
      lookups: AdjustmentLookups(
        sl<IApiClient>(),
        preferences: sl<PrefsStorageService>(),
      ),
      messages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.adjustmentDetail.path,
    name: FinanceRoutes.adjustmentDetail.name,
    builder: (_, state) => AdjustmentDetailPage(
      id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
      access: sl<AccessCubit>(),
      repository: AdjustmentRepository(sl<IApiClient>()),
      lookups: AdjustmentLookups(
        sl<IApiClient>(),
        preferences: sl<PrefsStorageService>(),
      ),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.statement.path,
    name: FinanceRoutes.statement.name,
    builder: (_, state) => StatementPage(
      partyId: int.tryParse(state.pathParameters['partyId'] ?? '') ?? -1,
      currencyId: int.tryParse(state.uri.queryParameters['currency'] ?? ''),
      access: sl<AccessCubit>(),
      repository: StatementRepository(sl<IApiClient>()),
      documents: StatementDocumentsRepository(sl<IApiClient>()),
      messages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.payments.path,
    name: FinanceRoutes.payments.name,
    builder: (_, _) => PaymentVouchersScreen(
      createCubit: () => sl<PaymentVouchersListCubit>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.newPayment.path,
    name: FinanceRoutes.newPayment.name,
    builder: (_, state) => PaymentEditorScreen(
      repository: sl<PaymentVouchersRepository>(),
      createLookups: () => sl<PaymentLookups>(),
      params: state.uri.queryParameters,
    ),
  ),
  GoRoute(
    path: FinanceRoutes.paymentDetail.path,
    name: FinanceRoutes.paymentDetail.name,
    builder: (_, state) => PaymentEditorScreen(
      repository: sl<PaymentVouchersRepository>(),
      createLookups: () => sl<PaymentLookups>(),
      id: int.tryParse(state.pathParameters['id']!) ?? -1,
    ),
  ),
  GoRoute(
    path: FinanceRoutes.cashCounts.path,
    name: FinanceRoutes.cashCounts.name,
    builder: (_, _) => CashCountListPage(
      repository: sl<CashCountRepository>(),
      messages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.overview.path,
    name: FinanceRoutes.overview.name,
    builder: (context, _) => overview?.call(context) ?? const FinanceOverviewScreen(),
    routes: [
      GoRoute(
        path: FinanceRoutes.openingBalancesSegment,
        name: FinanceRoutes.openingBalances.name,
        onExit: (context, _) async {
          final scope = UnsavedChangesGuardScope.maybeOf(context);
          if (scope == null) return true;
          final branch = scope.activeBranchIndex;
          if (!await scope.guard.confirmBranch(branch) || !context.mounted) {
            return false;
          }
          scope.guard.discardBranch(branch);
          return true;
        },
        builder: (_, _) => OpeningPage(repository: sl<OpeningRepository>()),
      ),
    ],
  ),
  GoRoute(
    path: FinanceRoutes.expenses.path,
    name: FinanceRoutes.expenses.name,
    builder: (_, _) => ExpensesPage(
      repository: sl<ExpensesRepository>(),
      receipts: sl<ExpenseReceipts>(),
      flashMessages: sl<FlashMessages>(),
      access: sl<AccessCubit>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.expenseReview.path,
    name: FinanceRoutes.expenseReview.name,
    builder: (_, _) => ExpenseReviewPage(
      access: sl<AccessCubit>(),
      repository: sl<ExpenseReviewRepository>(),
      expenses: sl<ExpensesRepository>(),
      flashMessages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.expenseDetail.path,
    name: FinanceRoutes.expenseDetail.name,
    builder: (_, state) => ExpenseDetailPage(
      id: int.tryParse(state.pathParameters['id'] ?? ''),
      readBranch: int.tryParse(state.uri.queryParameters['branch'] ?? ''),
      repository: sl<ExpensesRepository>(),
      receipts: sl<ExpenseReceipts>(),
      access: sl<AccessCubit>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.deferredExpenses.path,
    name: FinanceRoutes.deferredExpenses.name,
    builder: (_, _) => DeferredExpensePage(
      remote: DeferredExpenseRemote(sl<IApiClient>()),
      messages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.revaluation.path,
    name: FinanceRoutes.revaluation.name,
    builder: (_, state) => RevaluationPage(
      remote: sl<RevaluationRepository>(),
      messages: sl<FlashMessages>(),
      period: int.tryParse(state.uri.queryParameters['period'] ?? ''),
    ),
  ),
  GoRoute(
    path: FinanceRoutes.payroll.path,
    name: FinanceRoutes.payroll.name,
    builder: (_, state) => PayrollPage(
      remote: PayrollRemote(sl<IApiClient>()),
      messages: sl<FlashMessages>(),
      employee: int.tryParse(state.uri.queryParameters['employee'] ?? ''),
      month: DateTime.tryParse(state.uri.queryParameters['month'] ?? ''),
    ),
  ),
  GoRoute(
    path: BalancesRoutes.balances.path,
    name: BalancesRoutes.balances.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: BalancesPage(access: sl<AccessCubit>()),
    ),
  ),
  GoRoute(
    path: FinanceMasterRoutes.categoriesReasons.path,
    name: FinanceMasterRoutes.categoriesReasons.name,
    builder: (_, state) {
      final kind = state.uri.queryParameters['kind'] == 'payment_reason'
          ? FinanceMasterKind.paymentReason
          : FinanceMasterKind.expenseCategory;
      return BlocProvider.value(
        value: sl<AccessCubit>(),
        child: FinanceMasterPage(
          initialKind: kind,
          initialSearch: state.uri.queryParameters['search'] ?? '',
        ),
      );
    },
  ),
];
