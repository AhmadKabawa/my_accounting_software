import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:equatable/equatable.dart';

import '../domain/opening_models.dart';

class OpeningScope extends Equatable {
  const OpeningScope({
    required this.user,
    required this.branch,
    required this.canOperate,
    required this.steps,
    required this.warehouses,
    this.settings = false,
    this.accounting = false,
    this.stockCorrection = false,
    this.partyCorrection = false,
  });

  static const route = Permission(
    'accounting.manage|accounting.view|finance.manage|settings.manage',
  );
  final String user;
  final int? branch;
  final bool canOperate, accounting, settings, stockCorrection, partyCorrection;
  final Set<OpeningStep> steps;
  final Set<(int, int?)> warehouses;

  static OpeningScope? from(AccessCubit access) {
    final snapshot = access.state.snapshot;
    if (snapshot == null || !access.can(route)) return null;
    final accounting = access.can(const Permission('accounting.manage'));
    final parties = access.can(const Permission('parties.view'));
    return OpeningScope(
      user: snapshot.userId,
      accounting: accounting,
      branch: access.state.selectedBranchId,
      canOperate: access.canOperateInSelectedBranch,
      settings: access.can(const Permission('settings.manage')),
      stockCorrection: access.canOperate(const Permission('inventory.adjust')),
      partyCorrection: access.can(const Permission('balance.adjust')),
      warehouses: {
        for (final warehouse in snapshot.warehouses)
          (warehouse.id, warehouse.branchId),
      },
      steps: {
        if (accounting && access.can(const Permission('costs.view')))
          OpeningStep.stock,
        if (accounting || access.can(const Permission('finance.manage')))
          OpeningStep.cash,
        if (accounting && parties) ...[
          OpeningStep.customers,
          OpeningStep.suppliers,
        ],
        if (accounting ||
            access.can(const Permission('settings.manage')) ||
            access.can(const Permission('accounting.view')))
          OpeningStep.readiness,
      },
    );
  }

  bool operates(int? id) => id == null || (canOperate && branch == id);

  @override
  List<Object?> get props => [
    user,
    branch,
    canOperate,
    steps,
    warehouses,
    settings,
    accounting,
    stockCorrection,
    partyCorrection,
  ];
}
