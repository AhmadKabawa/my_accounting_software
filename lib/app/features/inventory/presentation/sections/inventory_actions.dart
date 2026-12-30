part of '../inventory_page.dart';

List<Widget> _inventoryActions(_Slot slot) {
  final snapshot = slot.cubit.scope.snapshot;
  final count = CountScope(snapshot);
  final reorder = ReorderScope(snapshot);
  final query = slot.state.query;
  final warehouse = query.warehouse;
  final product = query.product;
  final productName = slot.cubit.options.productName(product);
  final actions = [
    if (query.tab == StockTab.balances &&
        product != null &&
        productName != null &&
        _showsProductPolicy(slot.cubit))
      AppMenuEntry(
        label: ProductReorderKeys.action,
        icon: AppIcons.reorderLevels,
        onSelected: () => _openProductPolicy(
          slot.context,
          slot.cubit,
          query,
          product,
          productName,
        ),
      ),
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

bool _showsProductPolicy(InventoryCubit cubit) =>
    sl.isRegistered<ProductReorderRepository>() &&
    ReorderScope(cubit.scope.snapshot).can(ReorderScope.read);

Future<void> _openProductPolicy(
  BuildContext context,
  InventoryCubit cubit,
  InventoryQuery query,
  int id,
  String name,
) async {
  if (!_showsProductPolicy(cubit)) return;
  await showProductReorderPolicy(
    context,
    repository: sl<ProductReorderRepository>(),
    access: cubit.access,
    productId: id,
    productName: name,
    warehouseId: query.warehouse,
    onSaved: () {
      if (!cubit.isClosed) cubit.refresh();
    },
  );
}
