import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_cart_models.dart';
import '../cart/portal_cart_cubit.dart';
import '../widgets/order_time.dart';
import '../cart/portal_cart_state.dart';
import '../cart/portal_orders_cubit.dart';
import '../localization/portal_cart_keys.dart';
import '../localization/portal_keys.dart';
import '../routing/portal_cart_routes.dart';
import '../routing/sales_portal_routes.dart';

String _key(PortalCartsQuery q) =>
    q.sort == PortalCartSort.orderNo ? 'order_no' : 'sent_at';
String _number(BuildContext context, PortalCartSummary row) =>
    row.orderNo?.toString() ?? CommonKeys.noValue.tr(context: context);

class PortalOrdersPage extends StatelessWidget {
  const PortalOrdersPage({super.key, required this.cart});
  final PortalCartCubit cart;

  @override
  Widget build(BuildContext context) =>
      CrudListScreen<
        PortalCartSummary,
        PortalCartsQuery,
        PortalOrdersCubit,
        Never
      >(
        config: CrudListConfig(
          screenId: 'portal.orders',
          titleKey: PortalCartKeys.orders,
          manageAccess: PortalRoutes.order,
          searchHintKey: PortalCartKeys.search,
          addLabelKey: PortalCartKeys.orders,
          createCubit: () => PortalOrdersCubit(
            cart.branchId,
            cart.repository,
            sl<FlashMessages>(),
          ),
          rowId: (row) => row.uuid,
          itemLabel: (row) => _number(context, row),
          capabilities: const CrudCapabilities(
            showAddAction: false,
            showRowActions: false,
            duplicate: false,
            bulkSelection: false,
          ),
          viewModes: const [AppViewMode.table, AppViewMode.cards],
          breadcrumb: (_) => AppBreadcrumb(
            items: [
              AppBreadcrumbItem(
                label: PortalKeys.catalog,
                onTap: () => context.go(PortalRoutes.catalog.path),
              ),
              const AppBreadcrumbItem(label: PortalCartKeys.orders),
            ],
          ),
          filterControls: (_) => const [],
          activeFilters: (slot) => [
            if (slot.state.query.statuses.isNotEmpty)
              FilterBarFilter(
                id: 'status',
                label: PortalCartKeys.status,
                value: PortalCartKeys.returned.tr(context: context),
                onRemove: () => slot.cubit.filter(false),
              ),
            if (slot.state.query.search.isNotEmpty)
              FilterBarFilter(
                id: FilterBar.searchFilterId,
                label: PortalCartKeys.orderNo,
                value: slot.state.query.search,
                onRemove: () => slot.cubit.searchChanged(''),
              ),
          ],
          sort: CrudSortConfig(
            maxSorts: 1,
            options: const [
              FilterBarSortOption(
                key: 'order_no',
                label: PortalCartKeys.orderNo,
              ),
              FilterBarSortOption(key: 'sent_at', label: PortalCartKeys.sentAt),
            ],
            current: (q) => [FilterBarSort(_key(q), q.ascending)],
            tableKey: _key,
            tableAscending: (q) => q.ascending,
            apply: (c, sorts) => c.sort(
              sorts.firstOrNull?.key,
              sorts.firstOrNull?.ascending ?? false,
            ),
            applyTable: (c, sort) => c.sort(sort.key, sort.ascending),
          ),
          onPageSizeChanged: (c, size) => c.resize(size),
          statsBuilder: (slot) => ListQueryStats<bool>(
            requestKey: (slot.cubit, slot.state.query),
            refreshing: slot.state.isRefreshing,
            selected: slot.state.query.statuses.isNotEmpty,
            onSelected: slot.cubit.filter,
            items: const [
              StatItem(
                labelKey: PortalCartKeys.all,
                value: null,
                icon: AppIcons.salesInvoices,
                tone: AppBadgeTone.neutral,
                filter: false,
              ),
              StatItem(
                labelKey: PortalCartKeys.returned,
                value: null,
                icon: AppIcons.shiftHistory,
                tone: AppBadgeTone.warning,
                filter: true,
              ),
            ],
            loadCounts: () => slot.cubit.counts(slot.state.query),
          ),
          dataSection: (data) =>
              CrudDataSection<
                PortalCartSummary,
                PortalCartsQuery,
                PortalOrdersCubit
              >(
                data: data,
                columns: _columns,
                labels: const CrudLabels(edit: PortalCartKeys.orders),
                icon: AppIcons.salesInvoices,
                emptyTitleKey: PortalCartKeys.noOrders,
                emptyDescriptionKey: PortalCartKeys.empty,
                noResultsTitleKey: PortalCartKeys.noMatch,
                noResultsDescriptionKey: PortalKeys.resetHint,
                onRowTap: (row) async {
                  await context.push<void>(PortalCartRoutes.savedFor(row.uuid));
                  if (!data.cubit.isClosed) await data.cubit.refresh();
                },
                cardBuilder: (context, row) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: context.ui.spacing.xs,
                  children: [
                    for (final col in _columns)
                      Wrap(
                        spacing: context.ui.spacing.sm,
                        children: [
                          AppText(col.labelKey),
                          col.cellBuilder(context, row),
                        ],
                      ),
                  ],
                ),
              ),
        ),
      );
}

final _columns = <DataTableColumn<PortalCartSummary>>[
  DataTableColumn(
    labelKey: PortalCartKeys.orderNo,
    numeric: true,
    sortKey: 'order_no',
    priority: DataTableColumnPriority.primary,
    cellBuilder: (context, row) => AppText.raw(_number(context, row)),
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.status,
    priority: DataTableColumnPriority.primary,
    cellBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppBadge(label: row.status.label),
        if (row.returnReason case final reason?) AppText.raw(reason),
      ],
    ),
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.customer,
    cellBuilder: (context, row) =>
        AppText.raw(row.customerName ?? CommonKeys.noValue.tr(context: context)),
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.lines,
    numeric: true,
    cellBuilder: (_, row) => AppText.raw(row.lineCount.toString()),
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.pieces,
    numeric: true,
    cellBuilder: (_, row) => AppText.raw(row.pieceCount.toString()),
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.total,
    numeric: true,
    cellBuilder: (_, row) {
      final total = row.approxTotal;
      final currency = row.currency;
      return total != null &&
              currency != null &&
              total.currencyId == currency.currencyId
          ? AppBatchedMoneyText.resolved(money: total, currency: currency)
          : const AppText(CommonKeys.noValue);
    },
  ),
  DataTableColumn(
    labelKey: PortalCartKeys.sentAt,
    sortKey: 'sent_at',
    cellBuilder: (context, row) => orderTime(context, row.sentAt),
  ),
  DataTableColumn(
    labelKey: CommonKeys.updatedAt,
    cellBuilder: (context, row) =>
        orderTime(context, DateTime.tryParse(row.updatedAt)),
  ),
];
