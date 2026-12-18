import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'sales_units_actions.dart';
import 'sales_units_keys.dart';
import 'sales_units_panel_keys.dart';
import 'sales_units_query.dart';
import 'sales_units_shell_keys.dart';

typedef SalesUnitsTask = ({SalesUnitsAction action, AppKey label});

abstract final class SalesUnitsTaskCatalog {
  static List<SalesUnitsTask> tasksFor(
    SalesUnitsTab tab, {
    Set<SalesUnitsAction>? available,
  }) {
    final tasks = _tasks(tab);
    return available == null
        ? tasks
        : tasks
              .where((task) => available.contains(task.action))
              .toList(growable: false);
  }

  static List<SalesUnitsTask> _tasks(SalesUnitsTab tab) => switch (tab) {
    SalesUnitsTab.variants => const [
      (action: SalesUnitsAction.unit, label: SalesUnitsKeys.bulkSetUnit),
      (action: SalesUnitsAction.color, label: SalesUnitsKeys.bulkSetColor),
      (action: SalesUnitsAction.size, label: SalesUnitsKeys.bulkSetSize),
      (action: SalesUnitsAction.status, label: SalesUnitsKeys.filterStatus),
      (
        action: SalesUnitsAction.labels,
        label: SalesUnitsShellKeys.primaryLabels,
      ),
    ],
    SalesUnitsTab.price => const [
      (
        action: SalesUnitsAction.price,
        label: SalesUnitsShellKeys.primaryPricing,
      ),
      (
        action: SalesUnitsAction.completeMissing,
        label: SalesUnitsKeys.completePrices,
      ),
      (
        action: SalesUnitsAction.percentage,
        label: SalesUnitsPanelKeys.percentageChange,
      ),
      (
        action: SalesUnitsAction.copyFromList,
        label: SalesUnitsPanelKeys.copyFromList,
      ),
      (
        action: SalesUnitsAction.clearAutomatic,
        label: SalesUnitsPanelKeys.clearAutomatic,
      ),
      (
        action: SalesUnitsAction.marketCost,
        label: SalesUnitsPanelKeys.marketCost,
      ),
      (
        action: SalesUnitsAction.copyModelPrice,
        label: SalesUnitsPanelKeys.copyModelPrice,
      ),
      (
        action: SalesUnitsAction.accountingCost,
        label: SalesUnitsPanelKeys.accountingCost,
      ),
      (
        action: SalesUnitsAction.priceCards,
        label: SalesUnitsPanelKeys.priceCards,
      ),
      (
        action: SalesUnitsAction.marketCostHistory,
        label: SalesUnitsPanelKeys.marketCostHistory,
      ),
    ],
    SalesUnitsTab.barcode => const [
      (
        action: SalesUnitsAction.generateBarcode,
        label: SalesUnitsKeys.generateInternalBarcode,
      ),
      (
        action: SalesUnitsAction.factoryBarcode,
        label: SalesUnitsKeys.scanFactoryBarcode,
      ),
      (action: SalesUnitsAction.labels, label: SalesUnitsPanelKeys.printLabels),
    ],
    SalesUnitsTab.print || SalesUnitsTab.quantity => const [
      (
        action: SalesUnitsAction.labels,
        label: SalesUnitsShellKeys.primaryLabels,
      ),
    ],
    SalesUnitsTab.summary => const [],
  };

  static SalesUnitsAction? resolve(
    SalesUnitsTab tab,
    SalesUnitsAction? action, {
    Set<SalesUnitsAction>? available,
  }) {
    final tasks = tasksFor(tab, available: available);
    return tasks.any((task) => task.action == action)
        ? action
        : tasks.firstOrNull?.action;
  }
}
