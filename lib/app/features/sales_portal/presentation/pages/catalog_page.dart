import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:flutter/material.dart';

import '../localization/portal_keys.dart';
import '../routing/sales_portal_routes.dart';
import '../widgets/product_card.dart';

int portalColumns(BuildContext context, double width) {
  final gap = context.ui.spacing.md;
  final fit = ((width + gap) / (AppFieldWidth.small.of(context) + gap)).floor();
  if (ScreenEngine.isMobile(context) ||
      width < AppFieldWidth.medium.of(context) * 2) {
    return 2;
  }
  if (ScreenEngine.isDesktop(context) &&
      width >= ScreenEngine.compactContentBreakpoint) {
    return fit.clamp(4, 6).toInt();
  }
  return fit.clamp(3, 4).toInt();
}

const catalogSorts = [
  FilterBarSortOption(key: 'name', label: PortalKeys.sortByName),
  FilterBarSortOption(key: 'newest', label: PortalKeys.newest),
  FilterBarSortOption(key: 'price_asc', label: PortalKeys.priceAsc),
  FilterBarSortOption(key: 'price_desc', label: PortalKeys.priceDesc),
];

/// T and Q are the repository's product and query. The view owns no DTOs.
class PortalCatalogPage<
  T,
  Q extends PagedQuery<Q>,
  C extends PagedListCubit<T, Q, E>,
  E
>
    extends StatelessWidget {
  const PortalCatalogPage({
    super.key,
    required this.createCubit,
    required this.productId,
    required this.productName,
    required this.card,
    required this.amounts,
    required this.sort,
    required this.counts,
    required this.open,
    required this.activeFilters,
    required this.actions,
    required this.onPageSize,
    this.customer = false,
    this.availability = false,
    this.queryChanged,
  });

  final C Function() createCubit;
  final int Function(T) productId;
  final String Function(T) productName;
  final PortalProductCard Function(BuildContext, T) card;
  final List<Money> Function(List<T>) amounts;
  final CrudSortConfig<Q, C> sort;
  final Future<List<int?>> Function(Q) counts;
  final ValueChanged<T> open;
  final List<FilterBarFilter> Function(CrudSlotContext<T, Q, C>) activeFilters;
  final List<Widget> Function(CrudSlotContext<T, Q, C>) actions;
  final void Function(C, int) onPageSize;
  final bool customer, availability;
  final ValueChanged<Q>? queryChanged;

  @override
  Widget build(BuildContext context) => CrudListScreen<T, Q, C, E>(
    key: ValueKey(customer),
    config: CrudListConfig<T, Q, C, E>(
      screenId: customer ? 'portal.customer' : 'portal.catalog',
      titleKey: PortalKeys.title,
      manageAccess: PortalRoutes.access,
      searchHintKey: PortalKeys.search,
      addLabelKey: PortalKeys.title,
      createCubit: createCubit,
      onQueryChanged: (_, query) => queryChanged?.call(query),
      rowId: productId,
      itemLabel: productName,
      sort: sort,
      capabilities: const CrudCapabilities(
        showAddAction: false,
        showRowActions: false,
        duplicate: false,
        bulkSelection: false,
      ),
      breadcrumb: (_) => const SizedBox.shrink(),
      viewModes: const [AppViewMode.grid],
      filterControls: (_) => const [],
      extraToolbarActions: actions,
      activeFilters: activeFilters,
      onPageSizeChanged: onPageSize,
      statsBuilder: (slot) => ListQueryStats<PortalKeys>(
        requestKey: (slot.cubit, slot.state.query, availability),
        refreshing: slot.state.isRefreshing,
        items: [
          const StatItem(
            labelKey: PortalKeys.found,
            value: null,
            icon: AppIcons.products,
            tone: AppBadgeTone.neutral,
          ),
          if (availability)
            const StatItem(
              labelKey: PortalKeys.available,
              value: null,
              icon: AppIcons.stockBalances,
              tone: AppBadgeTone.neutral,
            ),
        ],
        loadCounts: () => counts(slot.state.query),
      ),
      dataSection: (data) => AppMoneyDisplayBatch(
        amounts: amounts(data.rows),
        kind: AppMoneyBatchKind.price,
        child: CrudDataSection<T, Q, C>(
          data: data,
          columns: const [],
          labels: const CrudLabels(edit: PortalKeys.product),
          icon: AppIcons.products,
          emptyTitleKey: PortalKeys.empty,
          emptyDescriptionKey: PortalKeys.emptyHint,
          noResultsTitleKey: PortalKeys.noResults,
          noResultsDescriptionKey: PortalKeys.resetHint,
          cardBuilder: card,
          gridBuilder: card,
          gridColumns: portalColumns,
          onRowTap: open,
        ),
      ),
    ),
  );
}
