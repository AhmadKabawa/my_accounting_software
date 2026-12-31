import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';

class InsightScope {
  const InsightScope._(this.snapshot, this.branch, this.warehouses, this.topics);
  final AccessSnapshot snapshot;
  final AccessBranch branch;
  final Map<int, String> warehouses;
  final List<Topic> topics;
  bool get costs => snapshot.permissions.any(
    (p) => p.covers(Permissions.costs.view),
  );

  static InsightScope? resolve(AccessSnapshot snapshot, int? id) {
    final branch = snapshot.viewableBranches.where((b) => b.id == id).firstOrNull;
    if (branch == null || branch.id <= 0) return null;
    bool can(Permission permission) =>
        snapshot.permissions.any((p) => p.covers(permission));
    final reports = can(const Permission('reports.view'));
    final costs = can(Permissions.costs.view);
    final accounting = can(Permissions.accounting.view);
    final office = accounting || can(Permissions.finance.view) ||
        can(Permissions.finance.manage);
    final warehouses = {
      for (final w in snapshot.warehouses)
        if (w.branchId == branch.id &&
            (w.type != 'CENTRAL' || can(Permissions.warehouse.centralAccess)))
          w.id: w.name,
    };
    final inventory = can(Permissions.inventory.view) && warehouses.isNotEmpty;
    final topics = [
      if (office && BalanceScope(snapshot).allowsBranch(branch.id)) Topic.balances,
      if (reports && costs && accounting) Topic.income,
      if (reports) Topic.sales,
      if (office && can(Permissions.finance.payments)) Topic.vouchers,
      if (inventory && (can(Permissions.sales.view) ||
          can(Permissions.purchasing.view))) Topic.movement,
      if (inventory) Topic.stock,
      if (inventory && reports && costs) Topic.valuation,
    ];
    if (topics.isEmpty) return null;
    return InsightScope._(snapshot, branch, warehouses, topics);
  }
}

abstract interface class InsightSource {
  Future<Breakdown> read(Topic topic, Window window);
  Future<Map<int, CurrencyDisplay>> currencies(Set<int> ids);
  void close();
}

typedef InsightFactory = InsightSource Function(InsightScope scope);
