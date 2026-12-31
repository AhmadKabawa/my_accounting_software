import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';
import 'package:accounting_software/app/routing/route_registry.dart';

void main() {
  test('every multi-page sidebar module has a registered overview route', () {
    final paths = buildRegisteredRouteRegistry()
        .map((route) => route.path)
        .toSet();

    expect(
      paths,
      containsAll([
        CatalogRoutes.hub.path,
        FinanceRoutes.overview.path,
        '/accounting/chart',
        '/accounting/mapping',
        '/accounting/journal',
        '/accounting/journal/:id',
        '/accounting/periods',
        FinanceRoutes.payments.path,
        FinanceRoutes.newPayment.path,
        FinanceRoutes.paymentDetail.path,
        FinanceRoutes.expenses.path,
        FinanceRoutes.expenseDetail.path,
        FinanceRoutes.expenseReview.path,
        PricingRoutes.overview.path,
        PartiesRoutes.overview.path,
        PurchaseInvoicesRoutes.overview.path,
        ReturnsRoutes.list.path,
        ReturnsRoutes.create.path,
        ReturnsRoutes.detail.path,
        InventoryRoutes.overview.path,
        InventoryRoutes.damaged.path,
        OrgRoutes.overview.path,
        OrgRoutes.employees.path,
        OrgRoutes.posTerminals.path,
        OrgRoutes.newPosTerminal.path,
        InventoryRoutes.balances.path,
        InventoryRoutes.history.path,
        InventoryRoutes.transfers.path,
        InventoryRoutes.newTransfer.path,
        InventoryRoutes.transfer.path,
        SystemSettingsRoutes.overview.path,
      ]),
    );
  });
}
