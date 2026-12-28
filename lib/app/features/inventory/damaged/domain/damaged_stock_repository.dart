import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import '../../domain/inventory_models.dart';
import 'damaged_stock.dart';

abstract interface class DamagedStockRepository {
  /// [cancelled] completes normally when the caller abandons this read.
  Future<PaginatedResult<DamagedStock>> list(
    DamagedQuery query,
    InventoryScope scope, {
    Future<void>? cancelled,
  });
  Future<int?> count(DamagedQuery query, InventoryScope scope);
}

/// Shared scope constraint for both server filters and picker options.
List<AccessWarehouse> damagedWarehouses(InventoryScope scope, DamagedQuery query) =>
      scope.warehouses
          .where(
            (w) =>
                w.type == 'DAMAGED' &&
                (query.branch == null || query.branch == w.branchId) &&
                (query.warehouse == null || query.warehouse == w.id),
          )
          .toList();
