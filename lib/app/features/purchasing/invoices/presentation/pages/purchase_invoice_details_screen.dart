import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_read_view.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_draft_actions.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_document_actions.dart';

class PurchaseInvoiceDetailsScreen extends StatelessWidget {
  const PurchaseInvoiceDetailsScreen({
    super.key,
    required this.id,
    this.displayMode,
  });

  final int? id;
  final AppMoneyDisplayMode? displayMode;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    buildWhen: (_, current) => current.status != AccessStatus.loading,
    builder: _build,
  );

  Widget _build(BuildContext context, AccessState access) {
    if (access.status == AccessStatus.loading ||
        access.status == AccessStatus.initial) {
      return const AppPageBody(child: Center(child: AppSkeleton.card()));
    }
    if (access.status == AccessStatus.failure) {
      return const AppPageBody(
        child: _DetailMessage(PurchasingInvoiceKeys.detailLoadFailed),
      );
    }
    final snapshot = access.isReady ? access.snapshot : null;
    if (snapshot == null ||
        !PurchaseInvoiceAccess.can(
          snapshot,
          PurchaseInvoiceAccess.viewPermission,
        )) {
      return const AppPageBody(
        child: _DetailMessage(PurchasingInvoiceKeys.detailPermissionDenied),
      );
    }
    if (snapshot.viewableBranches.isEmpty) {
      return const AppPageBody(
        child: _DetailMessage(PurchasingInvoiceKeys.detailBranchDenied),
      );
    }
    final invoiceId = id;
    if (invoiceId == null || invoiceId <= 0) {
      return const AppPageBody(
        child: InlineBanner(
          messageKey: PurchasingInvoiceKeys.detailNotFound,
          variant: InlineBannerVariant.error,
        ),
      );
    }
    return BlocProvider(
      key: ValueKey((
        invoiceId,
        PurchaseInvoiceAccess.sessionScope(snapshot, access.selectedBranchId),
      )),
      create: (_) => sl<PurchaseInvoiceEditorCubit>()..load(invoiceId),
      child:
          BlocBuilder<PurchaseInvoiceEditorCubit, PurchaseInvoiceEditorState>(
            builder: (context, state) {
              final cubit = context.read<PurchaseInvoiceEditorCubit>();
              return AppPageBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppPageHeader(
                      titleKey: PurchasingInvoiceKeys.details,
                      breadcrumb: AppBreadcrumb(
                        items: [
                          AppBreadcrumbItem(
                            label: PurchasingInvoiceKeys.title,
                            onTap: () =>
                                context.go(PurchaseInvoicesRoutes.list.path),
                          ),
                          const AppBreadcrumbItem(
                            label: PurchasingInvoiceKeys.details,
                          ),
                        ],
                      ),
                    ),
                    context.ui.spacing.gap(AppSpacing.md),
                    switch (state) {
                      PurchaseInvoiceEditorInitial() ||
                      PurchaseInvoiceEditorLoading() =>
                        const AppSkeleton.card(),
                      PurchaseInvoiceEditorDenied(:final branchDenied) =>
                        _DetailMessage(
                          branchDenied
                              ? PurchasingInvoiceKeys.detailBranchDenied
                              : PurchasingInvoiceKeys.detailPermissionDenied,
                        ),
                      PurchaseInvoiceEditorLoadFailed(:final failure) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DetailMessage(switch (failure) {
                            NotFoundFailure() =>
                              PurchasingInvoiceKeys.detailNotFound,
                            PermissionFailure() || UnauthorizedFailure() =>
                              PurchasingInvoiceKeys.detailPermissionDenied,
                            _ => PurchasingInvoiceKeys.detailLoadFailed,
                          }),
                          AppButton(
                            CommonKeys.retry,
                            onPressed: () => cubit.load(invoiceId),
                          ),
                        ],
                      ),
                      final PurchaseInvoiceEditorReady ready =>
                        switch (ready.invoice) {
                          null => const _DetailMessage(
                            PurchasingInvoiceKeys.detailNotFound,
                          ),
                          final invoice =>
                            !PurchaseInvoiceAccess.canView(
                                  snapshot,
                                  invoice.branchId,
                                )
                                ? const _DetailMessage(
                                    PurchasingInvoiceKeys.detailBranchDenied,
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: context.ui.spacing.md,
                                    children: [
                                      if (ready.requiresReview) ...[
                                        const _DetailMessage(
                                          PurchasingInvoiceKeys.saveNeedsReload,
                                        ),
                                        AppButton(
                                          CommonKeys.retry,
                                          onPressed: ready.isBusy
                                              ? null
                                              : () => cubit.load(invoiceId),
                                        ),
                                      ],
                                      if (ready.failure case final failure?)
                                        _DetailMessage(failure.messageKey),
                                      PurchaseInvoiceReadView(
                                        displayMode: displayMode,
                                        invoice: invoice,
                                        access: snapshot,
                                        actions: PurchaseInvoiceDocumentActions(
                                          access: snapshot,
                                          state: ready,
                                          editor: cubit,
                                          canSeeCosts: PurchaseInvoiceAccess.can(
                                            snapshot,
                                            PurchaseInvoiceAccess
                                                .costsPermission,
                                          ),
                                        ),
                                        groupActionsBuilder:
                                            purchaseInvoiceDraftActions(
                                              context,
                                              invoice: invoice,
                                              access: snapshot,
                                              state: ready,
                                              editor: cubit,
                                            ),
                                      ),
                                    ],
                                  ),
                        },
                    },
                  ],
                ),
              );
            },
          ),
    );
  }
}

class _DetailMessage extends StatelessWidget {
  const _DetailMessage(this.messageKey);

  final AppKey messageKey;

  @override
  Widget build(BuildContext context) =>
      InlineBanner(messageKey: messageKey, variant: InlineBannerVariant.error);
}
