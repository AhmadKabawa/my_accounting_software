import 'package:dartz/dartz.dart' hide State;
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_cubit.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';

class InventoryPage extends StatelessWidget {
  const InventoryPage({
    super.key,
    required this.repository,
    required this.access,
    this.variant,
  });
  final InventoryRepository repository;
  final AccessCubit access;
  final int? variant;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final scope = InventoryScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead)
        return DetailPageTemplate(
          titleKey: variant == null
              ? InventoryKeys.title
              : InventoryKeys.history,
          sections: const [],
          state:
              state.status == AccessStatus.loading ||
                  state.status == AccessStatus.initial
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: ErrorKeys.permission,
          onRetry: access.retry,
        );
      return _InventoryList(
        key: ValueKey(state),
        repository: repository,
        access: access,
        variant: variant,
        scope: scope,
      );
    },
  );
}

class _InventoryList extends StatefulWidget {
  const _InventoryList({
    super.key,
    required this.repository,
    required this.access,
    required this.scope,
    this.variant,
  });
  final InventoryRepository repository;
  final AccessCubit access;
  final InventoryScope scope;
  final int? variant;
  @override
  State<_InventoryList> createState() => _InventoryListState();
}

class _InventoryListState extends State<_InventoryList> {
  late Future<Either<Failure, StockLookups>> _options = widget.repository
      .lookups(widget.scope);
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, StockLookups>>(
        future: _options,
        builder: (context, snapshot) {
          final result = snapshot.data;
          final title = widget.variant == null
              ? InventoryKeys.title
              : InventoryKeys.history;
          Widget status(AppPageState state, [AppKey? error]) =>
              DetailPageTemplate(
                titleKey: title,
                sections: const [],
                state: state,
                errorKey: error,
                onRetry: () => setState(
                  () => _options = widget.repository.lookups(widget.scope),
                ),
              );
          if (result == null)
            return status(
              snapshot.hasError ? AppPageState.error : AppPageState.loading,
              CommonKeys.unknownError,
            );
          return result.fold(
            (e) => status(AppPageState.error, e.messageKey),
            (options) => BlocProvider.value(
              value: widget.access,
              child: CrudListScreen(
                config: inventoryConfig(
                  () => InventoryCubit(
                    widget.repository,
                    widget.access,
                    options,
                    sl<FlashMessages>(),
                    variant: widget.variant,
                  ),
                  options,
                  widget.variant,
                ),
              ),
            ),
          );
        },
      );
}

typedef _Slot = CrudSlotContext<StockRow, InventoryQuery, InventoryCubit>;
typedef _Data = CrudDataContext<StockRow, InventoryQuery, InventoryCubit>;
CrudListConfig<StockRow, InventoryQuery, InventoryCubit, PagedMutationKind>
inventoryConfig(
  InventoryCubit Function() create,
  StockLookups options,
  int? variant,
) => CrudListConfig(
  screenId: variant == null ? 'inventory.balances' : 'inventory.history',
  titleKey: variant == null ? InventoryKeys.title : InventoryKeys.history,
  manageAccess: InventoryScope.read,
  searchHintKey: InventoryKeys.product,
  addLabelKey: InventoryKeys.title,
  createCubit: create,
  rowId: (r) =>
      r['id'] ??
      r['transfer_item_id'] ??
      '${r['variant_id']}:${r['warehouse_id']}',
  itemLabel: (r) =>
      (r['product_name'] ??
              options.productName(
                options.variant(r['variant_id'] as int)?.product,
              ) ??
              r['variant_name'] ??
              '')
          .toString(),
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
    showStats: false,
    showSearch: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    current: (_) => const [],
    tableKey: (_) => null,
    tableAscending: (_) => false,
    apply: (_, _) {},
    applyTable: (_, _) {},
  ),
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: InventoryKeys.title,
        onTap: variant == null
            ? null
            : () => context.go(InventoryRoutes.balances.path),
      ),
      if (variant != null)
        const AppBreadcrumbItem(label: InventoryKeys.history),
    ],
  ),
  toolbarViewSelector: variant == null
      ? (slot) => AppTabs(
          selectedIndex: slot.state.query.tab.index,
          tabs: [
            const AppTab.selector(label: InventoryKeys.balances),
            AppTab(
              label: InventoryKeys.low,
              child: const SizedBox.shrink(),
              count: slot.cubit.lowCount,
            ),
            const AppTab.selector(label: InventoryKeys.transit),
          ],
          onChanged: (i) => slot.cubit.setQuery(
            slot.state.query.change(tab: StockTab.values[i]),
          ),
        )
      : null,
  headerExtras: (slot) => [
    if (variant != null) ...[
      AppText.raw(options.productName(options.variant(variant)?.product) ?? ''),
      AppText.raw(
        '${options.variant(variant)?.displayName ?? ''} ${options.variant(variant)?.sku ?? ''}',
      ),
      if (slot.cubit.summary != null)
        AppText.raw(
          '${InventoryKeys.available.tr(context: slot.context)}: ${slot.cubit.summary}',
        ),
    ] else
      const AppText(InventoryKeys.scoped),
  ],
  filterControls: (slot) => _filters(slot, options, variant),
  activeFilters: (slot) => _chips(slot, options),
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.change(pageSize: size)),
  dataSection: _data,
);
List<Widget> _filters(_Slot slot, StockLookups options, int? variant) {
  final q = slot.state.query;
  return [
    CoreEntityPickerField<int>(
      label: InventoryKeys.warehouse.tr(context: slot.context),
      selected: q.warehouse == null ? const [] : [q.warehouse!],
      options: [
        for (final w in slot.cubit.scope.warehouses)
          AppEntityOption(value: w.id, label: w.name, code: w.code),
      ],
      onChanged: (v) => slot.cubit.setQuery(
        q.change(warehouse: v.firstOrNull, clearWarehouse: v.isEmpty),
      ),
    ),
    if (variant == null) ...[
      CoreEntityPickerField<int>(
        label: InventoryKeys.product.tr(context: slot.context),
        selected: q.product == null ? const [] : [q.product!],
        options: [
          for (final p in options.products)
            AppEntityOption(value: p.id, label: p.name),
        ],
        onChanged: (v) => slot.cubit.setQuery(
          q.change(
            product: v.firstOrNull,
            clearProduct: v.isEmpty,
            clearVariant: true,
          ),
        ),
      ),
      CoreEntityPickerField<int>(
        label: InventoryKeys.variant.tr(context: slot.context),
        selected: q.variant == null ? const [] : [q.variant!],
        options: [
          for (final v in options.variants.where(
            (v) => q.product == null || v.product == q.product,
          ))
            AppEntityOption(value: v.id, label: v.displayName, code: v.sku),
        ],
        onChanged: (v) => slot.cubit.setQuery(
          q.change(variant: v.firstOrNull, clearVariant: v.isEmpty),
        ),
      ),
      AppSwitch(
        labelKey: InventoryKeys.damaged,
        value: q.damaged,
        onChanged: (v) => slot.cubit.setQuery(q.change(damaged: v)),
      ),
    ],
  ];
}

List<FilterBarFilter> _chips(_Slot s, StockLookups options) {
  final q = s.state.query;
  return [
    if (q.warehouse != null)
      FilterBarFilter(
        id: 'warehouse',
        label: InventoryKeys.warehouse,
        value: s.cubit.scope.warehouseName(q.warehouse) ?? '',
        onRemove: () => s.cubit.setQuery(q.change(clearWarehouse: true)),
      ),
    if (q.product != null)
      FilterBarFilter(
        id: 'product',
        label: InventoryKeys.product,
        value: options.productName(q.product) ?? '',
        onRemove: () =>
            s.cubit.setQuery(q.change(clearProduct: true, clearVariant: true)),
      ),
    if (!q.history && q.variant != null)
      FilterBarFilter(
        id: 'variant',
        label: InventoryKeys.variant,
        value: options.variant(q.variant!)?.sku ?? '',
        onRemove: () => s.cubit.setQuery(q.change(clearVariant: true)),
      ),
    if (q.damaged)
      FilterBarFilter(
        id: 'damaged',
        label: InventoryKeys.damaged,
        value: InventoryKeys.damaged.tr(context: s.context),
        onRemove: () => s.cubit.setQuery(q.change(damaged: false)),
      ),
  ];
}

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
  Widget source(BuildContext context, StockRow r) =>
      r['reference_type'] == 'PURCHASE' &&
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
  final columns = <DataTableColumn<StockRow>>[
    if (q.history) ...[
      DataTableColumn(
        labelKey: InventoryKeys.date,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => date(r),
      ),
      DataTableColumn(
        labelKey: InventoryKeys.type,
        cellBuilder: (_, r) => _type(r['movement_type']),
      ),
      DataTableColumn(
        labelKey: InventoryKeys.quantity,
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
          cellBuilder: (_, r) => _text(r['display_cost']),
        ),
    ] else ...[
      DataTableColumn(
        labelKey: InventoryKeys.product,
        priority: DataTableColumnPriority.primary,
        cellBuilder: identity,
      ),
      DataTableColumn(
        labelKey: InventoryKeys.warehouse,
        cellBuilder: (_, r) => wh(r),
      ),
      DataTableColumn(
        labelKey: transit ? InventoryKeys.transit : InventoryKeys.available,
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
          cellBuilder: (_, r) => _text(r['transfer_number']),
        ),
        DataTableColumn(
          labelKey: InventoryKeys.date,
          cellBuilder: (_, r) => date(r),
        ),
      ],
    ],
  ];
  return CrudDataSection<StockRow, InventoryQuery, InventoryCubit>(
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
            data.context?.push(
              InventoryRoutes.historyPath(r['variant_id'] as int),
            );
          },
  );
}
