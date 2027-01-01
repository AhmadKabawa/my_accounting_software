import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';

enum StockSection { stock, transfers, drafts, activity }

enum StockMetric {
  available,
  depleted,
  low,
  transit,
  damaged,
  incoming,
  outgoing;

  StockSection get section => switch (this) {
    transit || incoming || outgoing => StockSection.transfers,
    _ => StockSection.stock,
  };
}

bool centralSite(AccessWarehouse w) =>
    w.branchId == null || w.type == 'CENTRAL';

List<AccessWarehouse> dashboardSites(InventoryScope scope, int branch) => scope
    .warehouses
    .where((w) => centralSite(w) || w.branchId == branch)
    .toList();

typedef DashboardRow = Map<String, dynamic>;

class StockReport {
  StockReport(this.data, int branch, List<int> ids, StockSection section)
    : asOf = DateTime.parse(data['as_of'] as String).toLocal(),
      rows = (data['rows'] as List<Object?>).cast<DashboardRow>() {
    final actual = (data['scope'] as List<Object?>).cast<int>().toSet();
    if (data['complete'] != true ||
        data['branch_id'] != branch ||
        actual.length != ids.length ||
        !actual.containsAll(ids) ||
        ids.isEmpty) {
      throw const FormatException('Invalid stock report scope');
    }
    for (final row in rows) {
      if (section != StockSection.transfers &&
          !actual.contains(row['warehouse_id'])) {
        throw const FormatException('Outside stock scope');
      }
    }
    if (section == StockSection.stock || section == StockSection.transfers) {
      final stock = section == StockSection.stock;
      for (final key
          in stock
              ? ['available', 'depleted', 'damaged', 'low', 'total']
              : ['transit', 'total']) {
        count(key);
      }
      for (final id in ids) {
        for (final key
            in stock
                ? ['available', 'low', 'damaged']
                : ['incoming', 'outgoing']) {
          count(key, id);
        }
      }
    }
  }

  final DashboardRow data;
  final DateTime asOf;
  final List<DashboardRow> rows;

  int count(String key, [int? site]) {
    final record = site == null
        ? data
        : (data['sites'] as List<Object?>).cast<DashboardRow>().singleWhere(
            (r) => r['warehouse_id'] == site,
          );
    return record[key] as int;
  }
}

abstract interface class StockReader {
  Future<StockReport?> dashboard({
    required int branch,
    required List<int> ids,
    required StockSection section,
    required void Function(void Function()) registerCancel,
    required int days,
    required int offset,
    StockMetric? metric,
  });
}
