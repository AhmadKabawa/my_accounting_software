import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/prefs_storage_service.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_access.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_repository.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_lookups.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_editor.dart';
import 'package:accounting_software/app/features/finance/statements/domain/statement_access.dart';
import 'package:accounting_software/app/features/finance/statements/presentation/statement_keys.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/receipt_payment_dialog.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

abstract final class FinanceRoutes {
  static const choosePayment = chooseReceiptPayment;
  static String supplierPayment(int branch, int supplier, int invoice) =>
      '/finance/payments/new?branch=$branch&supplier=$supplier&invoice=$invoice';
  static String openNewPayment({
    required int branch,
    required bool customer,
    int? partyId,
  }) => Uri(
    path: newPayment.path,
    queryParameters: {
      'branch': '$branch',
      'type': customer ? 'customerReceipt' : 'supplierPayment',
      if (partyId != null) 'party': '$partyId',
    },
  ).toString();

  static int? paymentBranch(AccessCubit? access, {int? branch}) {
    if (access == null ||
        !access.state.isReady ||
        !access.can(Permissions.finance.payments)) {
      return null;
    }
    final eligible =
        access.state.snapshot?.viewableBranches
            .where((scope) => scope.canOperate)
            .map((scope) => scope.id)
            .toList() ??
        [];
    if (branch != null) return eligible.contains(branch) ? branch : null;
    final selected = access.state.selectedBranchId;
    if (eligible.contains(selected)) return selected;
    eligible.sort();
    return eligible.firstOrNull;
  }

  static Future<void> launchPayment(
    BuildContext context, {
    required bool customer,
    int? branch,
    int? partyId,
    int? supplierRoleId,
    int? invoiceId,
  }) async {
    final allowed = paymentBranch(context.read<AccessCubit?>(), branch: branch);
    if (allowed == null || !context.mounted) return;
    final path = supplierRoleId != null && invoiceId != null
        ? supplierPayment(allowed, supplierRoleId, invoiceId)
        : openNewPayment(branch: allowed, customer: customer, partyId: partyId);
    await context.push(path);
  }

  static const statement = RouteItem(
    '/finance/statements/:partyId',
    'finance.statement',
  );
  static const statementLabel = StatementKeys.title;
  static bool canStatement(AccessCubit? access) =>
      access?.can(StatementAccess.read) ?? false;
  static String statementPath(int id, {int? currencyId}) => Uri(
    path: '/finance/statements/$id',
    queryParameters: currencyId == null ? null : {'currency': '$currencyId'},
  ).toString();

  static String? statementSourcePath(
    AccessCubit access,
    String? type,
    int? id,
    String? number,
  ) {
    if (id == null || number == null) return null;
    return switch (type) {
      'PAYMENT' when paymentBranch(access) != null => '/finance/payments/$id',
      'PURCHASE' when access.can(Permissions.purchases.view) =>
        '/purchasing/invoices/$id',
      'BALANCE_ADJUSTMENT' when access.can(AdjustmentAccess.read) =>
        adjustmentPath(id),
      _ => null,
    };
  }

  static const balanceAdjustments = RouteItem(
    '/finance/balance-adjustments',
    'finance.balanceAdjustments',
  );
  static const adjustmentDetail = RouteItem(
    '/finance/balance-adjustments/:id',
    'finance.adjustmentDetail',
  );
  static String adjustmentPath(int id) => '/finance/balance-adjustments/$id';
  static bool canAdjust(AccessCubit access) =>
      access.can(AdjustmentAccess.manage);
  static Future<bool?> launchAdjustment(
    BuildContext context,
    AccessCubit access, {
    required int partyId,
    int? currencyId,
  }) => showAdjustmentEditor(
    context,
    access: access,
    repository: AdjustmentRepository(sl<IApiClient>()),
    lookups: AdjustmentLookups(
      sl<IApiClient>(),
      preferences: sl<PrefsStorageService>(),
    ),
    partyId: partyId,
    currencyId: currencyId,
  );

  static const expenses = RouteItem('/finance/expenses', 'finance.expenses');
  static const expenseReview = RouteItem(
    '/finance/expenses/review',
    'finance.expenseReview',
  );
  static const expenseDetail = RouteItem(
    '/finance/expenses/:id',
    'finance.expenseDetail',
  );
  static const deferredExpenses = RouteItem(
    '/finance/deferred-expenses',
    'finance.deferredExpenses',
  );
  static const revaluation = RouteItem(
    '/finance/fx-revaluation',
    'finance.revaluation',
  );
  static const payments = RouteItem('/finance/payments', 'finance.payments');
  static const newPayment = RouteItem(
    '/finance/payments/new',
    'finance.newPayment',
  );
  static const paymentDetail = RouteItem(
    '/finance/payments/:id',
    'finance.paymentDetail',
  );
  static const payroll = RouteItem('/finance/payroll', 'finance.payroll');
  static const overview = RouteItem('/finance', 'finance.overview');
}
