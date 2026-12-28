import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';

class ReportScope {
  const ReportScope(this.snapshot);
  final AccessSnapshot snapshot;
  static const read = Permission('reports.view');
  static const costs = Permission('costs.view');

  bool _has(Permission permission) =>
      snapshot.permissions.any((granted) => granted.covers(permission));
  bool get canRead => _has(read);
  bool get canReadCost => canRead && _has(costs);
  List<ReportType> get types => [
    if (canRead) ReportType.sales,
    if (canReadCost) ...[ReportType.valuation, ReportType.profit],
  ];
  bool allows(ReportQuery query) => types.contains(query.type) &&
      (query.branchId == null ||
          snapshot.viewableBranches.any((branch) => branch.id == query.branchId)) &&
      (query.warehouseId == null || snapshot.warehouses.any((warehouse) =>
          warehouse.id == query.warehouseId &&
          (query.branchId == null || warehouse.branchId == query.branchId)));
}
