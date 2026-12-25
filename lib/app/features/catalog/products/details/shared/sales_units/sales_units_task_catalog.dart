import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_control_catalog.dart';
import 'sales_units_actions.dart';
import 'sales_units_keys.dart';
import 'sales_units_panel_keys.dart';
import 'sales_units_query.dart';
import 'sales_units_shell_keys.dart';

enum SalesUnitsTaskGroup { data, pricing, cost, print }

typedef SalesUnitsTask = ({SalesUnitsAction action, AppKey label});

abstract final class SalesUnitsTaskCatalog {
  static List<SalesUnitsTask> tasksFor(
    SalesUnitsTab tab, {
    Set<SalesUnitsAction>? available,
  }) {
    final tasks = _tasks(tab).where(
      (task) =>
          (available == null || available.contains(task.action)) &&
          ProductControlCatalog.isOn(
            ProductControlCatalog.idForAction(task.action.name),
            ProductControlSurface.productPage,
          ) &&
          (AppConfig.marketCost ||
              !{
                SalesUnitsAction.marketCost,
                SalesUnitsAction.marketCostHistory,
              }.contains(task.action)) &&
          (AppConfig.workPanelCostBatch ||
              task.action != SalesUnitsAction.accountingCost),
    );
    return [
      for (final group in SalesUnitsTaskGroup.values)
        ...tasks.where((task) => groupOf(task.action) == group),
    ];
  }

  static SalesUnitsTaskGroup groupOf(SalesUnitsAction action) =>
      switch (action) {
        SalesUnitsAction.unit ||
        SalesUnitsAction.color ||
        SalesUnitsAction.size ||
        SalesUnitsAction.status ||
        SalesUnitsAction.generateBarcode ||
        SalesUnitsAction.factoryBarcode => SalesUnitsTaskGroup.data,
        SalesUnitsAction.accountingCost ||
        SalesUnitsAction.marketCost ||
        SalesUnitsAction.marketCostHistory => SalesUnitsTaskGroup.cost,
        SalesUnitsAction.labels ||
        SalesUnitsAction.priceCards => SalesUnitsTaskGroup.print,
        _ => SalesUnitsTaskGroup.pricing,
      };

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
    SalesUnitsTab.print => const [
      (
        action: SalesUnitsAction.labels,
        label: SalesUnitsShellKeys.primaryLabels,
      ),
    ],
    SalesUnitsTab.summary || SalesUnitsTab.quantity => const [],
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
