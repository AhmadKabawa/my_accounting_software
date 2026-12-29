part of '../inventory_page.dart';

Widget _withProductBalance(_Data data, Widget rows) {
  final q = data.query;
  final options = data.cubit.options;
  final productId = q.product;
  final productName = options.productName(productId);
  if (q.history ||
      q.tab != StockTab.balances ||
      productId == null ||
      q.variant != null ||
      q.search.trim().isNotEmpty ||
      productName == null ||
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
    name: productName,
    load: () =>
        data.cubit.repository.productBalance(q, data.cubit.scope, options),
    details: rows,
  );
}

class _InventoryProductBalance extends StatefulWidget {
  const _InventoryProductBalance({
    super.key,
    required this.name,
    required this.load,
    required this.details,
  });

  final String name;
  final Future<Either<Failure, StockProductBalance>> Function() load;
  final Widget details;

  @override
  State<_InventoryProductBalance> createState() =>
      _InventoryProductBalanceState();
}

class _InventoryProductBalanceState extends State<_InventoryProductBalance> {
  late Future<Either<Failure, StockProductBalance>> _balance = widget.load();
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        AppText.raw(widget.name, type: AppTextType.titleSmall),
        FutureBuilder(
          future: _balance,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppLoadingIndicator(),
              );
            }
            final value = snapshot.data?.fold<StockProductBalance?>(
              (_) => null,
              (balance) => balance,
            );
            if (value == null) {
              return Wrap(
                spacing: context.ui.spacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const AppText(InventoryKeys.productBalanceUnavailable),
                  AppButton(
                    CommonKeys.retry,
                    variant: AppButtonVariant.text,
                    onPressed: () => setState(() => _balance = widget.load()),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [
                if (value.partitions.isEmpty && !value.hasUnknownUnits)
                  const AppText(InventoryKeys.noRows),
                for (final balance in value.partitions)
                  Wrap(
                    spacing: context.ui.spacing.md,
                    runSpacing: context.ui.spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppText.raw(balance.unit.name),
                      _quantity(InventoryKeys.available, balance.available),
                      _quantity(InventoryKeys.reserved, balance.reserved),
                    ],
                  ),
                if (value.hasUnknownUnits)
                  const AppText(InventoryKeys.productBalanceUnknownUnits),
              ],
            );
          },
        ),
      ],
    );
    if (adapter == null) {
      return AppCollapsible(header: identity, child: widget.details);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        adapter.stockCountLine(
          identity: identity,
          expanded: _expanded,
          onToggle: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded) widget.details,
      ],
    );
  }

  Widget _quantity(AppKey label, Decimal quantity) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      AppText(label, type: AppTextType.bodySmall),
      AppText.raw('$quantity'),
    ],
  );
}
