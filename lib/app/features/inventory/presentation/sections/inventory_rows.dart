part of '../inventory_page.dart';

Widget _text(Object? value) => value == null || value.toString().isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value.toString());
Widget _warehouse(_Data data, int? id) =>
    data.cubit.scope.warehouseName(id) == null
    ? const AppText(InventoryKeys.outsideScope)
    : AppText.raw(data.cubit.scope.warehouseName(id)!);
Widget _type(Object? value) => AppText(switch (value) {
  'PURCHASE_IN' => InventoryKeys.purchaseIn,
  'SALE_OUT' => InventoryKeys.saleOut,
  'TRANSFER_IN' => InventoryKeys.transferIn,
  'TRANSFER_OUT' => InventoryKeys.transferOut,
  'ADJUSTMENT_IN' => InventoryKeys.adjustmentIn,
  'ADJUSTMENT_OUT' => InventoryKeys.adjustmentOut,
  'SALES_RETURN' => InventoryKeys.salesReturn,
  'PURCHASE_RETURN' => InventoryKeys.purchaseReturn,
  'OPENING' => InventoryKeys.opening,
  _ => CommonKeys.noValue,
});
Widget _data(_Data data) {
  final q = data.query;
  final transit = q.tab == StockTab.transit;
  final low = q.tab == StockTab.low;
  final options = data.cubit.options;
  Widget product(StockRow r) => _text(
    r['product_name'] ??
        options.productName(options.variant(r['variant_id'] as int)?.product),
  );
  Widget name(StockRow r) => _text(
    options.variant(r['variant_id'] as int)?.displayName ?? r['variant_name'],
  );
  // Product-first identity: SKU is supplementary, not a standalone list column.
  Widget identity(BuildContext context, StockRow r) {
    final sku = r['sku'] ?? options.variant(r['variant_id'] as int)?.sku;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        product(r),
        name(r),
        if (sku != null && sku.toString().isNotEmpty)
          AppText.raw(
            '${InventoryKeys.sku.tr(context: context)}: $sku',
            type: AppTextType.bodySmall,
          ),
      ],
    );
  }

  Widget wh(StockRow r) => transit
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _warehouse(data, r['from_warehouse_id'] as int?),
            _warehouse(data, r['to_warehouse_id'] as int?),
          ],
        )
      : _warehouse(data, r['warehouse_id'] as int?);
  Widget date(StockRow r) => AppDateText(
    value: DateTime.tryParse(
      (r['movement_date'] ?? r['shipped_at'] ?? '').toString(),
    )?.toLocal(),
  );
  Widget qty(StockRow r) => q.history
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(
              '${r['direction'] == 'IN' ? '+' : '-'}${r['quantity']}',
            ),
            AppText(
              r['direction'] == 'IN'
                  ? InventoryKeys.inDirection
                  : InventoryKeys.outDirection,
            ),
          ],
        )
      : _text(r[transit ? 'quantity_in_transit' : 'quantity_available']);
  Widget shortage(StockRow r) =>
      AppBadge(label: InventoryKeys.shortage, tone: AppBadgeTone.error);
  Widget deficit(StockRow r) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      shortage(r),
      _text(
        (Decimal.parse(r['min_quantity'].toString()) -
                Decimal.parse(r['quantity_available'].toString()))
            .toString(),
      ),
    ],
  );
  Widget source(BuildContext context, StockRow r) {
    if (r['adjustment_source'] case final StockAdjustmentReference adjustment) {
      final scope = CountScope(data.cubit.scope.snapshot);
      final id = adjustment.id;
      if (id != null &&
          id > 0 &&
          scope.warehouses.any(
            (warehouse) => warehouse.id == adjustment.warehouseId,
          )) {
        return AppButton(
          CountKeys.detail,
          variant: AppButtonVariant.outlined,
          onPressed: () => context.push(InventoryRoutes.adjustmentPath(id)),
        );
      }
      return const AppText(CountKeys.detail);
    }
    return (r['movement_type'] == 'TRANSFER_IN' ||
                r['movement_type'] == 'TRANSFER_OUT') &&
            r['reference_id'] is int &&
            TransferScope(data.cubit.scope.snapshot).canRead
        ? AppButton(
            TransferKeys.detail,
            variant: AppButtonVariant.outlined,
            onPressed: () => context.push(
              InventoryRoutes.transferPath(r['reference_id'] as int),
            ),
          )
        : (r['movement_type'] == 'PURCHASE_RETURN' ||
                  r['reference_type'] == 'PURCHASE_RETURN') &&
              r['reference_id'] is int &&
              ReturnsRoutes.canRead(data.cubit.scope.snapshot)
        ? AppButton(
            InventoryKeys.purchaseReturn,
            variant: AppButtonVariant.outlined,
            onPressed: () => context.push(
              ReturnsRoutes.detailPath(r['reference_id'] as int),
            ),
          )
        : r['reference_type'] == 'PURCHASE' &&
              r['reference_id'] is int &&
              data.cubit.scope.can(const Permission('purchasing.view'))
        ? AppButton(
            InventoryKeys.purchase,
            variant: AppButtonVariant.outlined,
            onPressed: () => context.pushNamed(
              "purchasing.invoices.detail",
              pathParameters: {"id": r["reference_id"].toString()},
            ),
          )
        : r['reference_type'] == 'PURCHASE'
        ? const AppText(InventoryKeys.purchase)
        : _text(r['reference_type']);
  }

  final columns = <DataTableColumn<StockRow>>[
    if (q.history) ...[
      DataTableColumn(
        labelKey: InventoryKeys.date,
        sortKey: 'date',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => date(r),
      ),
      DataTableColumn(
        labelKey: InventoryKeys.type,
        cellBuilder: (_, r) => _type(r['movement_type']),
      ),
      DataTableColumn(
        labelKey: InventoryKeys.quantity,
        sortKey: 'quantity',
        numeric: true,
        cellBuilder: (_, r) => qty(r),
      ),
      DataTableColumn(
        labelKey: InventoryKeys.warehouse,
        cellBuilder: (_, r) => wh(r),
      ),
      DataTableColumn(labelKey: InventoryKeys.source, cellBuilder: source),
      if (data.cubit.scope.canSeeCosts)
        DataTableColumn(
          labelKey: InventoryKeys.cost,
          cellBuilder: (_, r) {
            final cost = r['display_cost'] as StockUnitCost?;
            return cost == null
                ? const AppText(CommonKeys.unavailable)
                : AppBatchedMoneyText(
                    money: cost.money,
                    currency: cost.currency,
                  );
          },
        ),
    ] else ...[
      DataTableColumn(
        labelKey: InventoryKeys.product,
        sortKey: 'product',
        priority: DataTableColumnPriority.primary,
        cellBuilder: identity,
      ),
      DataTableColumn(
        labelKey: InventoryKeys.warehouse,
        cellBuilder: (_, r) => wh(r),
      ),
      DataTableColumn(
        labelKey: transit ? InventoryKeys.transit : InventoryKeys.available,
        sortKey: 'quantity',
        numeric: true,
        cellBuilder: (_, r) => qty(r),
      ),
      if (!transit)
        DataTableColumn(
          labelKey: InventoryKeys.reserved,
          numeric: true,
          cellBuilder: (_, r) => _text(r['quantity_reserved']),
        ),
      if (low) ...[
        DataTableColumn(
          labelKey: InventoryKeys.minimum,
          numeric: true,
          cellBuilder: (_, r) => _text(r['min_quantity']),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.shortage,
          numeric: true,
          cellBuilder: (_, r) => deficit(r),
        ),
      ],
      if (transit) ...[
        DataTableColumn(
          labelKey: InventoryKeys.source,
          cellBuilder: (context, r) =>
              r['transfer_id'] is int &&
                  TransferScope(data.cubit.scope.snapshot).canRead
              ? AppButton.raw(
                  r['transfer_number'].toString(),
                  variant: AppButtonVariant.text,
                  onPressed: () => context.push(
                    InventoryRoutes.transferPath(r['transfer_id'] as int),
                  ),
                )
              : _text(r['transfer_number']),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.date,
          cellBuilder: (_, r) => date(r),
        ),
      ],
    ],
  ];
  final rows = AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [
      if (data.cubit.scope.canSeeCosts)
        for (final row in data.rows)
          if (row['display_cost'] case final StockUnitCost cost) cost.money,
    ],
    child: CrudDataSection<StockRow, InventoryQuery, InventoryCubit>(
      data: data,
      labels: const CrudLabels(edit: InventoryKeys.history),
      icon: AppIcons.warehouses,
      emptyTitleKey: q.history
          ? InventoryKeys.noMoves
          : transit
          ? InventoryKeys.noTransit
          : low
          ? InventoryKeys.noLow
          : InventoryKeys.noRows,
      emptyDescriptionKey: InventoryKeys.scoped,
      noResultsTitleKey: InventoryKeys.noResults,
      noResultsDescriptionKey: InventoryKeys.clear,
      columns: columns,
      cardBuilder: (context, r) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in columns)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: AppText(c.labelKey)),
                Expanded(child: c.cellBuilder(context, r)),
              ],
            ),
        ],
      ),
      onRowTap: q.history
          ? null
          : (StockRow r) {
              if (transit &&
                  r['transfer_id'] is int &&
                  TransferScope(data.cubit.scope.snapshot).canRead) {
                data.context?.push(
                  InventoryRoutes.transferPath(r['transfer_id'] as int),
                );
              } else {
                data.context?.push(
                  InventoryRoutes.historyPath(r['variant_id'] as int),
                );
              }
            },
    ),
  );
  final productId = q.product;
  final name = options.productName(productId);
  if (q.history ||
      q.tab != StockTab.balances ||
      productId == null ||
      q.variant != null ||
      q.search.trim().isNotEmpty ||
      name == null ||
      data.cubit.scope.ids(q).isEmpty) {
    return rows;
  }
  return _InventoryProductBalance(
    key: ValueKey((
      data.cubit,
      data.cubit.scope,
      data.cubit.balanceCountRevision,
      productId,
      q.warehouse,
      q.damaged,
    )),
    name: name,
    load: () =>
        data.cubit.repository.productBalance(q, data.cubit.scope, options),
    details: rows,
  );
}
