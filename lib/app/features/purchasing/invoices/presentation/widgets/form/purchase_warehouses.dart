import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import '../../../domain/purchase_invoice_access.dart';

/// Active receiving warehouses the user may use for one branch.
List<AccessWarehouse> purchaseWarehousesFor(
  AccessSnapshot access,
  int branchId,
) {
  final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
  return [
    for (final warehouse in access.warehouses)
      if (allowed.contains(warehouse.id) &&
          (warehouse.branchId == null || warehouse.branchId == branchId))
        warehouse,
  ];
}
