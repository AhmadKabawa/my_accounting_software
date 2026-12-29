part of '../inventory_page.dart';

Widget _inventoryCounts(_Slot slot) {
  final query = slot.state.query;
  return ListQueryStats<Enum>(
    requestKey: (
      slot.cubit,
      slot.cubit.balanceCountRevision,
      query.search,
      query.history,
      query.variant,
      query.warehouse,
      query.product,
      query.damaged,
    ),
    refreshing: slot.state.isRefreshing,
    selected: query.history ? query.direction : query.tab,
    items: [
      if (query.history) ...const [
        StatItem(
          labelKey: InventoryKeys.inDirection,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: StockDirection.incoming,
        ),
        StatItem(
          labelKey: InventoryKeys.outDirection,
          value: null,
          icon: AppIcons.logout,
          tone: AppBadgeTone.info,
          filter: StockDirection.outgoing,
        ),
      ] else ...const [
        StatItem(
          labelKey: InventoryKeys.lowRows,
          value: null,
          icon: AppIcons.warning,
          tone: AppBadgeTone.warning,
          filter: StockTab.low,
        ),
        StatItem(
          labelKey: InventoryKeys.transitRows,
          value: null,
          icon: AppIcons.warehouses,
          tone: AppBadgeTone.info,
          filter: StockTab.transit,
        ),
      ],
    ],
    loadCounts: () => slot.cubit.counts(query),
    onSelected: (filter) {
      switch (filter) {
        case final StockDirection direction:
          slot.cubit.setQuery(
            query.change(
              direction: direction,
              clearDirection: query.direction == direction,
            ),
          );
        case final StockTab tab:
          slot.cubit.setQuery(
            query.change(tab: query.tab == tab ? StockTab.balances : tab),
          );
      }
    },
  );
}
