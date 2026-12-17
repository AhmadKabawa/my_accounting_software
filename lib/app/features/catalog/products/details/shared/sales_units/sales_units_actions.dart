import 'sales_units_row_key.dart';
import 'sales_units_selection_scope.dart';

/// How an action runs over the selection.
enum SalesUnitsActionMode { bulk, sequential }

/// Every action of the control panel. Rules live here, not in widgets.
enum SalesUnitsAction {
  price(needsSaved: true),
  completeMissing(needsSaved: true),
  percentage(needsSaved: true),
  copyFromList(needsSaved: true),
  clearAutomatic(needsSaved: true),
  priceCards(needsSaved: true),
  copyModelPrice(needsSaved: true),
  accountingCost(needsSaved: true),
  marketCost(needsSaved: true),
  marketCostHistory(needsSaved: true, requiresSingle: true),
  status(needsSaved: true),
  unit(),
  size(),
  color(),
  generateBarcode(needsSaved: true),
  factoryBarcode(needsSaved: true, mode: SalesUnitsActionMode.sequential),
  labels(needsSaved: true),
  addVariant(needsSelection: false);

  const SalesUnitsAction({
    this.needsSaved = false,
    this.requiresSingle = false,
    this.needsSelection = true,
    this.mode = SalesUnitsActionMode.bulk,
  });

  final bool needsSaved;
  final bool requiresSingle;
  final bool needsSelection;
  final SalesUnitsActionMode mode;

  SalesUnitsActionPlan plan(List<SalesUnitsSelectionRow> selected) {
    final targets = [
      for (final row in selected)
        if (!needsSaved || row.key is SavedSalesUnitsRowKey) row,
    ];
    return SalesUnitsActionPlan(
      targets: targets,
      excludedCount: selected.length - targets.length,
      block: targets.isEmpty && needsSelection
          ? SalesUnitsActionBlock.noTargets
          : requiresSingle && targets.length > 1
          ? SalesUnitsActionBlock.multipleTargets
          : null,
    );
  }
}

enum SalesUnitsActionBlock { noTargets, multipleTargets }

enum SalesUnitsPanelCloseIntent { close, confirm, cancelConfirmation }

SalesUnitsPanelCloseIntent salesUnitsPanelCloseIntent({
  required bool hasUnsavedChanges,
  required bool confirmationVisible,
}) {
  if (confirmationVisible) return SalesUnitsPanelCloseIntent.cancelConfirmation;
  if (hasUnsavedChanges) return SalesUnitsPanelCloseIntent.confirm;
  return SalesUnitsPanelCloseIntent.close;
}

class SalesUnitsActionPlan {
  const SalesUnitsActionPlan({
    required this.targets,
    required this.excludedCount,
    this.block,
  });

  final List<SalesUnitsSelectionRow> targets;
  final int excludedCount;
  final SalesUnitsActionBlock? block;

  bool get canRun => block == null;
}

/// Shortcut chips: adds the whole group, or removes it if already selected.
Set<String> toggleSalesUnitsGroup(
  Set<String> selected,
  Iterable<SalesUnitsSelectionRow> rows,
  bool Function(SalesUnitsSelectionRow row) inGroup,
) {
  final group = {
    for (final row in rows)
      if (inGroup(row)) row.key.value,
  };
  return group.isNotEmpty && selected.containsAll(group)
      ? selected.difference(group)
      : selected.union(group);
}

/// Next row waiting for a sequential action (factory barcode scanning).
/// Derived from the selection, so removing a chip or changing the action
/// never leaves a stale queue behind.
SalesUnitsSelectionRow? nextSalesUnitsTarget(
  List<SalesUnitsSelectionRow> targets,
  Set<SalesUnitsRowKey> handled,
) {
  for (final row in targets) {
    if (!handled.contains(row.key)) return row;
  }
  return null;
}
