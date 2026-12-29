part of '../inventory_page.dart';

class _InventoryProductRows extends StatefulWidget {
  const _InventoryProductRows({required this.data});

  final _Data data;

  @override
  State<_InventoryProductRows> createState() => _InventoryProductRowsState();
}

class _InventoryProductRowsState extends State<_InventoryProductRows> {
  final _expanded = <Object>{};

  @override
  void didUpdateWidget(covariant _InventoryProductRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.query != oldWidget.data.query) _expanded.clear();
  }

  Widget _productLine(StockRow row) {
    final id = widget.data.rowId(row);
    final expanded = _expanded.contains(id);
    void toggle() => setState(() {
      if (!_expanded.remove(id)) _expanded.add(id);
    });
    final name = row['product_name'] as String;
    final balance = row['product_balance'] as StockProductBalance;
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (adapter == null)
          AppButton.raw(name, variant: AppButtonVariant.text, onPressed: toggle)
        else
          AppText.raw(name, type: AppTextType.titleSmall),
        for (final amount in balance.partitions)
          Wrap(
            spacing: context.ui.spacing.md,
            runSpacing: context.ui.spacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText.raw(amount.unit.name),
              _quantity(InventoryKeys.available, amount.available),
              _quantity(InventoryKeys.reserved, amount.reserved),
            ],
          ),
        if (balance.hasUnknownUnits)
          const AppText(InventoryKeys.productBalanceUnknownUnits),
      ],
    );
    return adapter?.stockCountLine(
          identity: identity,
          expanded: expanded,
          onToggle: toggle,
        ) ??
        identity;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return CrudDataSection<StockRow, InventoryQuery, InventoryCubit>(
      data: data,
      labels: const CrudLabels(edit: InventoryKeys.history),
      icon: AppIcons.warehouses,
      emptyTitleKey: InventoryKeys.noRows,
      emptyDescriptionKey: InventoryKeys.scoped,
      noResultsTitleKey: InventoryKeys.noResults,
      noResultsDescriptionKey: InventoryKeys.clear,
      columns: [
        DataTableColumn(
          labelKey: InventoryKeys.product,
          sortKey: 'product',
          priority: DataTableColumnPriority.primary,
          flex: 3,
          cellBuilder: (_, row) => _productLine(row),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.variantCount,
          sortKey: 'variantCount',
          numeric: true,
          cellBuilder: (_, row) => _text(row['variant_count']),
        ),
      ],
      cardBuilder: (context, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          _productLine(row),
          AppDetailFields(
            fields: [
              AppDetailField(
                InventoryKeys.variantCount,
                _text(row['variant_count']),
              ),
            ],
          ),
        ],
      ),
      expansion: DataRowExpansion(
        expandedIds: Set.unmodifiable(_expanded),
        builder: (context, row) => _ProductBalanceVariants(
          key: ValueKey((
            row['product_id'],
            data.query,
            data.cubit.balanceCountRevision,
          )),
          query: data.query,
          cubit: data.cubit,
          productId: row['product_id'] as int,
          policyAction: _showsProductPolicy(data.cubit)
              ? () => _openProductPolicy(
                  context,
                  data.cubit,
                  data.query,
                  row['product_id'] as int,
                  row['product_name'] as String,
                )
              : null,
        ),
      ),
    );
  }
}
