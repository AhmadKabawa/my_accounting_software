import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoices_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/pages/purchase_invoice_details_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';

List<RouteBase> buildPurchaseInvoicesGoRoutes() => [
  GoRoute(
    path: PurchaseInvoicesRoutes.list.path,
    name: PurchaseInvoicesRoutes.list.name,
    builder: (_, _) => const PurchaseInvoicesScreen(),
  ),
  GoRoute(
    path: PurchaseInvoicesRoutes.detail.path,
    name: PurchaseInvoicesRoutes.detail.name,
    builder: (_, state) => PurchaseInvoiceDetailsScreen(
      id: int.tryParse(state.pathParameters['id'] ?? ''),
    ),
  ),
];
