part of '../inventory_page.dart';

class _ProductBalanceVariants extends StatefulWidget {
  const _ProductBalanceVariants({
    super.key,
    required this.query,
    required this.cubit,
    required this.productId,
    this.policyAction,
  });

  final InventoryQuery query;
  final InventoryCubit cubit;
  final int productId;
  final VoidCallback? policyAction;

  @override
  State<_ProductBalanceVariants> createState() =>
      _ProductBalanceVariantsState();
}

class _ProductBalanceVariantsState extends State<_ProductBalanceVariants> {
  int _page = 1;
  late Future<Either<Failure, PaginatedResult<StockRow>>> _request = _load();

  Future<Either<Failure, PaginatedResult<StockRow>>> _load() =>
      widget.cubit.repository.productVariants(
        widget.query,
        widget.cubit.scope,
        productId: widget.productId,
        page: _page,
      );

  void _goTo(int page) => setState(() {
    _page = page;
    _request = _load();
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.sm,
    children: [
      if (widget.policyAction != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            ProductReorderKeys.action,
            variant: AppButtonVariant.outlined,
            onPressed: widget.policyAction,
          ),
        ),
      _variants(),
    ],
  );

  Widget _variants() => FutureBuilder(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: AppLoadingIndicator());
      }
      final response = snapshot.data;
      if (response == null) return _loadFailed();
      return response.fold(
        (failure) => _loadFailed(failure.messageKey),
        (page) => page.items.isEmpty && _page == 1
            ? const AppText(InventoryKeys.noRows)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.ui.spacing.sm,
                children: [
                  for (final row in page.items) _variant(context, row),
                  if (page.totalPages > 1 || _page > 1)
                    AppPaginationBar(
                      page: _page,
                      pageSize: widget.query.pageSize,
                      totalCount: page.totalCount,
                      shownCount: page.items.length,
                      onPageChanged: _goTo,
                    ),
                ],
              ),
      );
    },
  );

  Widget _loadFailed([
    AppKey label = InventoryKeys.productBalanceUnavailable,
  ]) => Wrap(
    spacing: context.ui.spacing.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppText(label),
      AppButton(
        CommonKeys.retry,
        variant: AppButtonVariant.text,
        onPressed: () => _goTo(_page),
      ),
    ],
  );

  Widget _variant(BuildContext context, StockRow row) {
    final label = [
      row['variant_name'],
      row['color_name'],
      row['size_name'],
      row['sku'],
    ].whereType<String>().where((text) => text.isNotEmpty).toSet().join(' · ');
    return AppDetailFields(
      fields: [
        AppDetailField(
          InventoryKeys.variant,
          AppButton.raw(
            label,
            variant: AppButtonVariant.text,
            onPressed: () => context.push(
              InventoryRoutes.historyPath(row['variant_id'] as int),
            ),
          ),
        ),
        AppDetailField(InventoryKeys.warehouse, _text(row['warehouse_name'])),
        AppDetailField(
          InventoryKeys.available,
          _text(row['quantity_available']),
        ),
        AppDetailField(InventoryKeys.reserved, _text(row['quantity_reserved'])),
      ],
    );
  }
}
