import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoice_form_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/purchasing_overview_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';

List<RouteBase> buildPurchaseInvoicesGoRoutes({
  AppMoneyDisplayMode? Function(BuildContext)? displayModeOf,
}) => [
  GoRoute(
    path: PurchaseInvoicesRoutes.overview.path,
    name: PurchaseInvoicesRoutes.overview.name,
    builder: (_, _) => const PurchasingOverviewScreen(),
  ),
  GoRoute(
    path: PurchaseInvoicesRoutes.list.path,
    name: PurchaseInvoicesRoutes.list.name,
    builder: (_, _) => const PurchaseInvoicesScreen(),
  ),
  // Before the detail route: "new" must not be read as an id.
  GoRoute(
    path: PurchaseInvoicesRoutes.create.path,
    name: PurchaseInvoicesRoutes.create.name,
    builder: (_, state) => PurchaseInvoiceFormScreen(
      copyFrom: state.uri.queryParameters['copyFrom'],
      proposal: state.extra is PurchaseProposal
          ? state.extra as PurchaseProposal
          : null,
    ),
  ),
  GoRoute(
    path: PurchaseInvoicesRoutes.edit.path,
    name: PurchaseInvoicesRoutes.edit.name,
    builder: (_, state) => PurchaseInvoiceFormScreen(
      id: int.tryParse(state.pathParameters['id'] ?? ''),
    ),
  ),
  GoRoute(
    path: PurchaseInvoicesRoutes.detail.path,
    name: PurchaseInvoicesRoutes.detail.name,
    builder: (context, state) => PurchaseInvoiceDetailsScreen(
      id: int.tryParse(state.pathParameters['id'] ?? ''),
      displayMode: displayModeOf?.call(context),
    ),
  ),
];
