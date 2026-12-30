import 'dart:async';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_transaction_dialog.dart';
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
  static Future<({PaymentTask? pay})?> choosePayment(
    BuildContext context, {
    required int branch,
    required int supplier,
    required int invoice,
    required Money total,
    required AppKey title,
    required AppKey impact,
    required AppKey post,
  }) async {
    final editor = PaymentEditorCubit(
      sl<PaymentVouchersRepository>(),
      sl<PaymentLookups>(),
      branch,
      supplier: supplier,
      invoice: invoice,
    );
    try {
      return await chooseReceiptPayment(
        context,
        editor: editor,
        invoice: invoice,
        total: total,
        title: title,
        impact: impact,
        post: post,
      );
    } finally {
      await editor.close();
    }
  }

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
  }) => openVoucher(
    context,
    type: customer
        ? PaymentVoucherType.customerReceipt
        : PaymentVoucherType.supplierPayment,
    branch: branch,
    partyId: partyId,
    supplierRoleId: supplierRoleId,
    invoiceId: invoiceId,
  );

  static Future<void> launchSupplierRefund(
    BuildContext context, {
    required int returnId,
    required Money amount,
    required int branch,
    required int supplierRoleId,
    int? draftId,
  }) => openVoucher(
    context,
    type: PaymentVoucherType.refund,
    branch: branch,
    supplierRoleId: supplierRoleId,
    draftId: draftId,
    returnId: returnId,
    returnAmount: amount,
  );

  static Future<void> openVoucher(
    BuildContext context, {
    required PaymentVoucherType type,
    int? branch,
    int? partyId,
    int? supplierRoleId,
    int? invoiceId,
    int? draftId,
    int? returnId,
    Money? returnAmount,
  }) async {
    if (!type.genericEditable) {
      if (draftId != null &&
          paymentBranch(context.read<AccessCubit?>(), branch: branch) != null) {
        await context.push('/finance/payments/$draftId');
      }
      return;
    }
    if (returnId != null &&
        (type != PaymentVoucherType.refund ||
            supplierRoleId == null ||
            returnAmount == null ||
            !returnAmount.isPositive))
      return;
    final access = context.read<AccessCubit?>();
    final allowed = paymentBranch(access, branch: branch);
    if (access == null || allowed == null || !context.mounted) return;
    final editor = PaymentEditorCubit(
      sl<PaymentVouchersRepository>(),
      sl<PaymentLookups>(),
      allowed,
      id: draftId,
      type: type,
      openingParty: partyId,
      supplier: supplierRoleId,
      invoice: invoiceId,
      userId: access.state.snapshot?.userId,
      returnId: returnId,
      returnAmount: returnAmount,
    );
    try {
      if (draftId == null) {
        unawaited(editor.load());
      } else {
        await editor.load();
        if (!context.mounted || !editor.canOperate(access)) return;
        if (editor.ready && !editor.editable) {
          if (returnId == null)
            await context.push('/finance/payments/$draftId');
          return;
        }
      }
      final saved = await showPaymentTransaction(context, editor, access);
      if (saved != true || !context.mounted) return;
      if (editor.notice case final notice?) {
        MessageViewWidgets.showMessage(
          context,
          messageKey: notice,
          type: MessageType.success,
        );
      }
      final id = editor.id;
      if (!editor.editable && id != null && returnId == null) {
        await context.push('/finance/payments/$id');
      }
    } finally {
      await editor.close();
    }
  }

  static const statement = RouteItem(
    '/finance/statements/:partyId',
    'finance.statement',
  );
  static const statementLabel = StatementKeys.title;
  static bool canStatement(AccessCubit? access) =>
      access != null &&
      access.state.isReady &&
      StatementAccess.canRead(access.state.snapshot);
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

  static const cashCounts = RouteItem(
    '/finance/cash-counts',
    'finance.cashCounts',
  );
  static const openingBalancesSegment = 'opening-balances';
  static const openingBalances = RouteItem(
    '/finance/$openingBalancesSegment',
    'finance.openingBalances',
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
  static String expenseInBranch(int id, int branch) => Uri(
    path: '/finance/expenses/$id',
    queryParameters: {'branch': '$branch'},
  ).toString();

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
  static String paymentPath(int id) => '/finance/payments/$id';
  static const payroll = RouteItem('/finance/payroll', 'finance.payroll');
  static const paymentReasonsPath =
      '/finance/categories-reasons?kind=payment_reason';
  static const transfers = RouteItem('/finance/transfers', 'finance.transfers');
  static const transferDetail = RouteItem(
    '/finance/transfers/:id',
    'finance.transferDetail',
  );
  static const overview = RouteItem('/finance', 'finance.overview');
}
