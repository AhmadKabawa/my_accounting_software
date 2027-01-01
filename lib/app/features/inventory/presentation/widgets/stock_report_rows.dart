part of '../stock_dashboard_screen.dart';

class _ReportRow extends StatelessWidget {
  const _ReportRow(this.row, this.scope);
  final DashboardRow row;
  final InventoryScope scope;

  @override
  Widget build(BuildContext context) {
    final w = row['warehouse_id'] as int?;
    final product = row['product_id'] as int?;
    final ref = row['reference_id'] as int?;
    final unit =
        row['unit_name'] ??
        row['unit_id'] ??
        CommonKeys.noValue.tr(context: context);
    final rawDate =
        row['movement_date'] ?? row['adjustment_date'] ?? row['event_at'];
    final movement = row['movement_type'];
    final date = DateTime.tryParse(rawDate?.toString() ?? '')?.toLocal();
    final gap = context.ui.spacing.sm;
    final status = switch (row['status']) {
      'APPROVED' => _K.ship,
      'IN_TRANSIT' => _K.receive,
      'DRAFT' => w == null ? _K.approve : _K.draft,
      _ => null,
    };
    final path = switch (row) {
      {'transfer_number': String _, 'id': final int id} =>
        InventoryRoutes.transferPath(id),
      {'adjustment_number': String _, 'id': final int id} =>
        InventoryRoutes.adjustmentPath(id),
      {'movement_type': String _, 'variant_id': final int id} => Uri(
        path: InventoryRoutes.historyPath(id),
        queryParameters: {'warehouse': '$w'},
      ).toString(),
      {'min_quantity': String _} ||
      {'stocked': false} => ReorderRoutes.path(w, product: product),
      _ => InventoryRoutes.balancesPath(w!, product: product),
    };
    final source = ref == null
        ? null
        : switch (movement) {
            'TRANSFER_IN' ||
            'TRANSFER_OUT' => InventoryRoutes.transferPath(ref),
            'ADJUSTMENT_IN' || 'ADJUSTMENT_OUT'
                when row['reference_type'] == 'STOCK_ADJ' =>
              InventoryRoutes.adjustmentPath(ref),
            'PURCHASE_RETURN' when ReturnsRoutes.canRead(scope.snapshot) =>
              ReturnsRoutes.detailPath(ref),
            _ => null,
          };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (row['image_url'] case final String image)
            AppImage.square(
              image,
              size: AppComponentSize.large.of(context),
              shape: AppImageShape.rounded,
              semanticsLabel: row['product_name'] as String?,
            ),
          AppText.raw(
            (row['product_name'] ??
                    row['transfer_number'] ??
                    row['adjustment_number'])
                .toString(),
            type: AppTextType.titleSmall,
          ),
          if (row['sku'] != null)
            AppText.raw(
              [row['variant_name'], row['sku']].whereType<String>().join(' · '),
            ),
          if (w != null)
            AppText.raw(
              scope.warehouseName(w) ?? CommonKeys.noValue.tr(context: context),
            )
          else
            AppText.raw("${row['origin']} → ${row['destination']}"),
          if (status != null) AppText(status),
          if (date != null)
            AppText.raw(_date(context, date), type: AppTextType.bodySmall),
          if (row['min_quantity'] != null)
            AppText.raw(
              _K.limit.tr(
                context: context,
                namedArgs: {
                  'qty': row['quantity_available'].toString(),
                  'min': row['min_quantity'].toString(),
                  'unit': unit.toString(),
                },
              ),
            ),
          if (movement != null) ...[
            AppText(
              row['direction'] == 'IN'
                  ? InventoryKeys.inDirection
                  : InventoryKeys.outDirection,
            ),
            AppText.raw("${row['quantity']} $unit"),
            if (ref != null)
              AppText.raw(
                [row['reference_type'], ref].whereType<Object>().join(' · '),
              ),
          ],
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              AppButton(
                row['min_quantity'] != null ? _K.levels : _K.open,
                variant: AppButtonVariant.outlined,
                onPressed: () => context.push(path),
              ),
              if (source != null)
                AppButton(
                  _K.source,
                  variant: AppButtonVariant.text,
                  onPressed: () => context.push(source),
                )
              else if (ref != null &&
                  row['reference_type'] == 'PURCHASE' &&
                  scope.can(const Permission('purchasing.view')))
                AppButton(
                  _K.source,
                  variant: AppButtonVariant.text,
                  onPressed: () => context.pushNamed(
                    'purchasing.invoices.detail',
                    pathParameters: {'id': ref.toString()},
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
