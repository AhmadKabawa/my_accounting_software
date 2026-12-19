import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_read_view.dart';

class PurchaseInvoiceDetailsScreen extends StatelessWidget {
  const PurchaseInvoiceDetailsScreen({super.key, required this.id});

  final int? id;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>().state;
    final snapshot = access.isReady ? access.snapshot : null;
    if (!PurchaseInvoiceAccess.can(
      snapshot,
      PurchaseInvoiceAccess.viewPermission,
    )) {
      return const AppPageBody(child: _Denied());
    }
    final invoiceId = id;
    if (invoiceId == null || invoiceId <= 0) {
      return const AppPageBody(
        child: InlineBanner(
          messageKey: ErrorKeys.notFound,
          variant: InlineBannerVariant.error,
        ),
      );
    }
    return BlocProvider(
      key: ValueKey((invoiceId, snapshot)),
      create: (_) => sl<PurchaseInvoiceEditorCubit>()..load(invoiceId),
      child: BlocBuilder<PurchaseInvoiceEditorCubit,
          PurchaseInvoiceEditorState>(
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
                        onTap: () => context.go(PurchaseInvoicesRoutes.list.path),
                      ),
                      const AppBreadcrumbItem(
                        label: PurchasingInvoiceKeys.details,
                      ),
                    ],
                  ),
                  primaryAction: AppButton(
                    CommonKeys.retry,
                    onPressed: () => cubit.load(invoiceId),
                  ),
                ),
                switch (state) {
                  PurchaseInvoiceEditorInitial() ||
                  PurchaseInvoiceEditorLoading() =>
                    const Center(child: AppLoadingIndicator()),
                  PurchaseInvoiceEditorDenied() => const _Denied(),
                  PurchaseInvoiceEditorLoadFailed(:final failure) =>
                    MessageViewWidgets.failureBanner(failure),
                  PurchaseInvoiceEditorReady(:final invoice) =>
                    invoice == null ||
                            !PurchaseInvoiceAccess.canView(
                              snapshot, invoice.branchId,
                            )
                        ? const _Denied()
                        : PurchaseInvoiceReadView(
                            invoice: invoice,
                            access: snapshot!,
                          ),
                },
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Denied extends StatelessWidget {
  const _Denied();

  @override
  Widget build(BuildContext context) => const InlineBanner(
    messageKey: ErrorKeys.permission,
    variant: InlineBannerVariant.error,
  );
}

