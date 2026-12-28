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
