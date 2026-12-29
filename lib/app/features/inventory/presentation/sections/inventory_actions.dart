part of '../inventory_page.dart';

List<Widget> _inventoryActions(_Slot slot) {
  final snapshot = slot.cubit.scope.snapshot;
  final count = CountScope(snapshot);
  final reorder = ReorderScope(snapshot);
  final warehouse = slot.state.query.warehouse;
  final actions = [
    if (count.writable.isNotEmpty &&
        (warehouse == null || count.operates(warehouse)))
      AppMenuEntry(
        label: CountKeys.add,
        icon: AppIcons.add,
        onSelected: () =>
            slot.context.push(InventoryRoutes.newAdjustmentPath(warehouse)),
      ),
    if (count.canRead)
      AppMenuEntry(
        label: CountKeys.title,
        icon: AppIcons.checklist,
        onSelected: () => slot.context.push(InventoryRoutes.adjustments.path),
      ),
    if (reorder.can(ReorderScope.read) &&
        (warehouse == null || reorder.reads(warehouse)))
      AppMenuEntry(
        label: ReorderKeys.editLevels,
        icon: AppIcons.settings,
        onSelected: () => slot.context.push(
          ReorderRoutes.path(warehouse, product: slot.state.query.product),
        ),
      ),
  ];
  return [
    if (actions.isNotEmpty)
      AppMenu(
        entries: actions,
        tooltipKey: InventoryKeys.stockActions,
        labelKey: InventoryKeys.stockActions,
        icon: AppIcons.menu,
      ),
  ];
}
