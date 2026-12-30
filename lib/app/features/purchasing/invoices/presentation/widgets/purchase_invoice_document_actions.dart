import '../../domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import '../cubit/purchase_invoice_editor_cubit.dart';
import 'purchase_invoice_print_action.dart';
import '../cubit/purchase_invoice_editor_state.dart';
import '../localization/purchase_entry_keys.dart';
import '../localization/purchasing_invoice_keys.dart';
import '../routing/purchase_invoices_routes.dart';

/// Draft lifecycle: post (step two), edit, delete.
class PurchaseInvoiceDocumentActions extends StatelessWidget {
  const PurchaseInvoiceDocumentActions({
    super.key,
    required this.state,
    required this.editor,
    required this.canSeeCosts,
    this.access,
  });

  final PurchaseInvoiceEditorReady state;
  final PurchaseInvoiceEditorCubit editor;
  final bool canSeeCosts;
  final AccessSnapshot? access;

  @override
  Widget build(BuildContext context) {
    final invoice = state.invoice;
    final snapshot = access;
    final canCopy =
        invoice != null &&
        invoice.items.isNotEmpty &&
        snapshot != null &&
        canSeeCosts &&
        !state.requiresReview &&
        PurchaseInvoiceAccess.canView(snapshot, invoice.branchId) &&
        snapshot.viewableBranches.any(
          (branch) => PurchaseInvoiceAccess.canOperate(
            snapshot,
            branch.id,
            PurchaseInvoiceAccess.createPermission,
          ),
        );
    AppButton copyAction(int id) => AppButton(
      PurchasingInvoiceKeys.createFromInvoice,
      variant: AppButtonVariant.outlined,
      onPressed: state.isBusy
          ? null
          : () => context.push(PurchaseInvoicesRoutes.copyPath(id)),
    );

    if (invoice != null && invoice.isPosted) {
      final financeActions = canSeeCosts && !state.requiresReview;
      final canReturn = ReturnsRoutes.canReturn(access) && canSeeCosts;
      final canStart = ReturnsRoutes.canStart(access, invoice.branchId);
      if (!financeActions && !canReturn && !canCopy)
        return const SizedBox.shrink();
      return Wrap(
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        children: [
          if (financeActions && editor.canPay(invoice.branchId))
            if (editor.pendingPayment(invoice.id)) ...[
              AppButton(
                PurchasingInvoiceKeys.retryPayment,
                onPressed: state.isBusy ? null : editor.retryPayment,
              ),
              if (!state.isBusy)
                const AppText(PurchasingInvoiceKeys.paymentRetry),
            ] else
              AppButton(
                PurchasingInvoiceKeys.paymentVoucher,
                variant: AppButtonVariant.outlined,
                onPressed: state.isBusy
                    ? null
                    : () async {
                        await FinanceRoutes.launchPayment(
                          context,
                          customer: false,
                          branch: invoice.branchId,
                          supplierRoleId: invoice.supplierId,
                          invoiceId: invoice.id,
                        );
                        if (!editor.isClosed) await editor.load(invoice.id);
                      },
              ),
          if (canReturn)
            AppButton(
              ReturnKeys.invoiceAction,
              variant: AppButtonVariant.outlined,
              onPressed: state.isBusy || state.requiresReview || !canStart
                  ? null
                  : () async {
                      await context.push(
                        ReturnsRoutes.newPath(invoice: invoice.id),
                      );
                      if (!editor.isClosed) await editor.load(invoice.id);
                    },
            ),
          if (canReturn && !canStart) const AppText(ReturnKeys.branchDenied),
          if (financeActions)
            PurchaseInvoicePrintAction(id: invoice.id, enabled: !state.isBusy),
          if (canCopy) copyAction(invoice.id),        ],
      );
    }
    if (invoice == null || !invoice.isDraft || state.requiresReview) {
      return const SizedBox.shrink();
    }
    final idle = !state.isBusy;
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.xs,
      children: [
        if (state.canPost)
          AppButton(
            PurchasingInvoiceKeys.post,
            isLoading:
                state.operation == PurchaseInvoiceEditorOperation.posting,
            onPressed: idle && invoice.items.isNotEmpty
                ? () => _post(context)
                : null,
          ),
        if (state.canEdit && canSeeCosts)
          AppButton(
            PurchaseEntryKeys.edit,
            icon: AppIcons.edit,
            variant: AppButtonVariant.outlined,
            onPressed: idle
                ? () => context.go(PurchaseInvoicesRoutes.editPath(invoice.id))
                : null,
          ),
        if (canCopy) copyAction(invoice.id),
        if (state.canEdit)
          AppButton(
            PurchasingInvoiceKeys.deleteDraft,
            icon: AppIcons.delete,
            variant: AppButtonVariant.danger,
            isLoading:
                state.operation == PurchaseInvoiceEditorOperation.deleting,
            onPressed: idle ? () => _delete(context) : null,
          ),
      ],
    );
  }

  Future<void> _post(BuildContext context) async {
    final invoice = state.invoice!;
    if (canSeeCosts && editor.canPay(invoice.branchId)) {
      final action = await FinanceRoutes.choosePayment(
        context,
        branch: invoice.branchId,
        supplier: invoice.supplierId,
        invoice: invoice.id,
        total: invoice.total,
        title: PurchasingInvoiceKeys.postConfirmTitle,
        impact: PurchasingInvoiceKeys.postConfirmMessage,
        post: PurchasingInvoiceKeys.post,
      );
      if (action == null || editor.isClosed) return;
      if (action.pay == null) {
        await editor.postOnCredit();
      } else {
        await editor.postWithPayment(action.pay!);
      }
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      titleKey: PurchasingInvoiceKeys.postConfirmTitle,
      messageKey: PurchasingInvoiceKeys.postConfirmMessage,
      severity: ConfirmDialogSeverity.warning,
      confirmLabelKey: PurchasingInvoiceKeys.post,
    );
    if (confirmed && !editor.isClosed) await editor.postOnCredit();
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      titleKey: PurchaseEntryKeys.deleteTitle,
      messageKey: PurchaseEntryKeys.deleteMessage,
      severity: ConfirmDialogSeverity.critical,
      confirmLabelKey: CommonKeys.confirm,
    );
    if (!confirmed || editor.isClosed) return;
    if (await editor.deleteDraft() && context.mounted) {
      context.go(PurchaseInvoicesRoutes.list.path);
    }
  }
}
