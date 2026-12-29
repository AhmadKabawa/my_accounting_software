import '../../domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/pos_layout/pos_layout.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../cubit/purchase_invoice_form_cubit.dart';
import '../cubit/purchase_invoice_form_state.dart';
import '../localization/purchase_entry_keys.dart';
import '../localization/purchasing_invoice_keys.dart';
import '../routing/purchase_invoices_routes.dart';
import '../widgets/form/purchase_form_header.dart';
import '../widgets/form/purchase_form_lines.dart';
import '../widgets/form/purchase_form_totals.dart';

/// New invoice ([id] null) or edit of a saved draft. Posting happens on the
/// details screen, after the draft was saved.
class PurchaseInvoiceFormScreen extends StatelessWidget {
  const PurchaseInvoiceFormScreen({
    super.key,
    this.id,
    this.proposal,
    this.copyFrom,
  });

  final int? id;
  final String? copyFrom;
  final PurchaseProposal? proposal;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    buildWhen: (_, current) => current.status != AccessStatus.loading,
    builder: _build,
  );

  Widget _build(BuildContext context, AccessState access) {
    final snapshot = access.isReady ? access.snapshot : null;
    if (snapshot == null) {
      return const AppPageBody(child: AppSkeleton.card());
    }
    return BlocProvider(
      key: ValueKey((
        id,
        PurchaseInvoiceAccess.sessionScope(snapshot, access.selectedBranchId),
        proposal,
        copyFrom,
      )),
      create: (_) => sl<PurchaseInvoiceFormCubit>()
        ..start(
          id,
          proposal: proposal,
          copyFrom: copyFrom,
          preferredBranch: access.selectedBranchId,
        ),
      child: BlocBuilder<PurchaseInvoiceFormCubit, PurchaseInvoiceFormState>(
        builder: (context, state) {
          final cubit = context.read<PurchaseInvoiceFormCubit>();
          final references = sl<PurchaseInvoiceReferenceRepository>();
          return switch (state) {
            PurchaseInvoiceFormLoading() => const AppPageBody(
              child: AppSkeleton.card(),
            ),
            PurchaseInvoiceFormUnavailable(:final messageKey) => AppPageBody(
              child: InlineBanner(
                messageKey: messageKey,
                variant: InlineBannerVariant.error,
              ),
            ),
            PurchaseInvoiceFormReady() => FormPageTemplate(
              titleKey: id == null
                  ? PurchaseEntryKeys.newInvoice
                  : PurchaseEntryKeys.editInvoice,
              saveLabelKey: PurchasingInvoiceKeys.saveDraft,
              saving: state.saving,
              saveEnabled: state.canSave,
              dirty: state.dirty,
              onSave: () => _save(context, cubit),
              onCancel: () => _leave(context, state),
              footerSummary: purchaseFormTotals(state),
              layoutBuilder: (context, header, lines, footer) => _cashier(
                header: header,
                lines: lines,
                footer: footer,
                invoiceFields: PurchaseFormHeader(
                  state: state,
                  cubit: cubit,
                  references: references,
                  access: snapshot,
                ),
                state: state,
              ),
              child: PurchaseFormLines(
                state: state,
                cubit: cubit,
                references: references,
                access: snapshot,
                onCreateProduct: id == null
                    ? () => _create(
                        context,
                        cubit,
                        '${ProductsRoutes.newProduct.path}?quick=1',
                      )
                    : null,
              ),
            ),
          };
        },
      ),
    );
  }

  Widget _cashier({
    required Widget header,
    required Widget lines,
    required Widget footer,
    required Widget invoiceFields,
    required PurchaseInvoiceFormReady state,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= PosLayout.wideBreakpoint;
      final scroll = ListView(
        children: [
          if (state.messageKey case final message?)
            InlineBanner(
              messageKey: message,
              variant: InlineBannerVariant.error,
            ),
          if (!wide) ...[invoiceFields, context.ui.spacing.gap(AppSpacing.md)],
          lines,
          if (!state.canSave && !state.saving && !state.blocked)
            const InlineBanner(messageKey: PurchaseEntryKeys.incompleteForm),
        ],
      );
      return PosLayout(
        header: header,
        cart: scroll,
        summary: footer,
        settlementDetails: wide ? ListView(children: [invoiceFields]) : null,
      );
    },
  );

  Future<void> _save(
    BuildContext context,
    PurchaseInvoiceFormCubit cubit,
  ) async {
    final savedId = await cubit.save();
    if (savedId == null) return;
    // Let the template drop its unsaved-changes guard before navigating.
    await WidgetsBinding.instance.endOfFrame;
    if (context.mounted) context.go(PurchaseInvoicesRoutes.detailPath(savedId));
  }

  Future<void> _leave(
    BuildContext context,
    PurchaseInvoiceFormReady state,
  ) async {
    if (state.dirty &&
        !await showConfirmDialog(
          context,
          titleKey: CommonKeys.cancel,
          messageKey: TemplateKeys.unsavedChanges,
          severity: ConfirmDialogSeverity.warning,
        )) {
      return;
    }
    if (!context.mounted) return;
    final invoiceId = id ?? int.tryParse(copyFrom ?? '');
    context.go(
      invoiceId == null
          ? PurchaseInvoicesRoutes.list.path
          : PurchaseInvoicesRoutes.detailPath(invoiceId),
    );
  }

  Future<void> _create(
    BuildContext context,
    PurchaseInvoiceFormCubit cubit,
    String location,
  ) async {
    if (!cubit.stashNew()) return;
    await WidgetsBinding.instance.endOfFrame;
    if (context.mounted) context.go(location);
  }
}
