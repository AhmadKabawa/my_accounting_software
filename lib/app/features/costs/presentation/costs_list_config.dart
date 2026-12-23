import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cost_editor_dialog.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_effect.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_route_items.dart';
import 'package:accounting_software/app/features/costs/presentation/widgets/cost_currency_filter.dart';
import 'package:accounting_software/app/features/costs/presentation/widgets/cost_record_cells.dart';

const _labels = CrudLabels(edit: CostsKeys.editCost);

final costsListConfig =
    CrudListConfig<CostEntry, CostsQuery, CostsListCubit, CostsListEffect>(
      screenId: 'pricing.costs',
      titleKey: CostsKeys.title,
      manageAccess: Permissions.costs.manage,
      searchHintKey: CostsKeys.searchHint,
      addLabelKey: CostsKeys.editCost,
      createCubit: () => sl<CostsListCubit>(),
      rowId: (row) => row.variantId,
      itemLabel: (row) => row.productName,
      capabilities: const CrudCapabilities(
        showStats: false,
        showAddAction: false,
        duplicate: false,
        bulkSelection: false,
      ),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      breadcrumb: (_) => const AppBreadcrumb(
        items: [AppBreadcrumbItem(label: CostsKeys.title)],
      ),
      sort: CrudSortConfig(
        options: const [
          FilterBarSortOption(key: 'updated_at', label: CostsKeys.updatedAt),
          FilterBarSortOption(
            key: 'average_cost',
            label: CostsKeys.averageCost,
          ),
          FilterBarSortOption(
            key: 'last_purchase_cost',
            label: CostsKeys.lastPurchaseCost,
          ),
        ],
        maxSorts: 1,
        current: (query) => [FilterBarSort(query.sort, query.ascending)],
        tableKey: (query) => query.sort,
        tableAscending: (query) => query.ascending,
        apply: (cubit, sorts) {
          final sort = sorts.firstOrNull;
          cubit.setSort(
            sort?.key ?? cubit.initialQuery.sort,
            sort?.ascending ?? cubit.initialQuery.ascending,
          );
        },
        applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
      ),
      providersWrapper: (child) => BlocProvider(
        create: (_) => sl<CostsFormCubit>()..loadCurrencies(),
        child: child,
      ),
      filterControls: (slot) => [
        CostCurrencyFilter(
          lookup: slot.context.read<CostsFormCubit>(),
          currencyId: slot.state.query.currencyId,
          onChanged: slot.cubit.setCurrency,
        ),
      ],
      activeFilters: (slot) {
        final query = slot.state.query;
        final currencyId = query.currencyId;
        final currencies = slot.context.watch<CostsFormCubit>().currencies;
        return [
          if (query.search.isNotEmpty)
            FilterBarFilter(
              id: FilterBar.searchFilterId,
              label: CostsKeys.searchHint,
              value: query.search,
              onRemove: () => slot.cubit.searchChanged(''),
            ),
          if (currencyId != null)
            FilterBarFilter(
              id: 'currency',
              label: CostsKeys.currency,
              value:
                  currencies
                      .where((c) => c.id == currencyId)
                      .firstOrNull
                      ?.code ??
                  '#$currencyId',
              onRemove: () => slot.cubit.setCurrency(null),
            ),
        ];
      },
      extraToolbarActions: (slot) => [
        AppIconButton(
          AppIcons.sale,
          tooltipKey: CostsKeys.historyTitle,
          onPressed: () => slot.context.push(CostsRoutes.history.path),
        ),
      ],
      headerExtras: (slot) => [
        if (!slot.canManage)
          const InlineBanner(
            messageKey: CostsKeys.readOnly,
            variant: InlineBannerVariant.info,
          ),
        if (slot.cubit.searchWasTruncated &&
            slot.state.query.search.trim().isNotEmpty)
          const InlineBanner(
            messageKey: CostsKeys.searchNarrow,
            variant: InlineBannerVariant.info,
          ),
      ],
      onPageSizeChanged: (cubit, size) => cubit.setPageSize(size),
      flows: CrudFlowsConfig(
        labels: _labels,
        itemLabel: (row) => row.productName,
        showEditor: (context, {item, duplicate = false}) async =>
            item != null && await showCostEditor(context, item),
        onSaved: (cubit, {required isNew}) => cubit.onCostSaved(),
      ),
      dataSection: (data) =>
          CrudDataSection<CostEntry, CostsQuery, CostsListCubit>(
            data: data,
            columns: _columns,
            labels: _labels,
            cardBuilder: (context, row) =>
                costRecordCard(context, row, _columns),
            icon: AppIcons.payment,
            emptyTitleKey: CostsKeys.empty,
            emptyDescriptionKey: CostsKeys.emptyDescription,
            noResultsTitleKey: CostsKeys.noResults,
            noResultsDescriptionKey: CostsKeys.clearFiltersHint,
            onRowTap:
                AppConfig.productWorkPanel &&
                    sl.isRegistered<AccessCubit>() &&
                    ProductWorkPanelAccess.enabledFor(sl<AccessCubit>().state)
                ? (row) async {
                    final context = data.context;
                    if (context == null ||
                        !sl.isRegistered<ProductTaskLauncher>())
                      return;
                    await sl<ProductTaskLauncher>().openCost(
                      context,
                      productId: row.productId,
                      variantId: row.variantId,
                    );
                    if (context.mounted) await data.cubit.onCostSaved();
                  }
                : null,
            extraRowActions: data.showRowActions
                ? (context, row) => [
                    AppRowAction(
                      icon: AppIcons.products,
                      labelKey: CostsKeys.editModelCost,
                      onPressed: () async {
                        final saved = await showCostEditor(
                          context,
                          row,
                          model: true,
                        );
                        if (saved && context.mounted) {
                          await data.cubit.onCostSaved();
                        }
                      },
                    ),
                  ]
                : null,
          ),
    );

final _columns = <DataTableColumn<CostEntry>>[
  DataTableColumn(
    labelKey: CostsKeys.product,
    priority: DataTableColumnPriority.primary,
    flex: 2,
    cellBuilder: (_, row) =>
        AppText.raw(row.productName, type: AppTextType.titleSmall),
  ),
  DataTableColumn(
    labelKey: CostsKeys.sku,
    cellBuilder: (_, row) => ValueOrDash(value: row.sku),
  ),
  DataTableColumn(
    labelKey: CostsKeys.variant,
    cellBuilder: (_, row) => ValueOrDash(value: row.variantName),
  ),
  DataTableColumn(
    labelKey: CostsKeys.averageCost,
    numeric: true,
    sortKey: 'average_cost',
    cellBuilder: (_, row) => _amount(row, row.averageCost),
  ),
  DataTableColumn(
    labelKey: CostsKeys.lastPurchaseCost,
    numeric: true,
    sortKey: 'last_purchase_cost',
    cellBuilder: (_, row) => _amount(row, row.lastPurchaseCost),
  ),
  DataTableColumn(
    labelKey: CostsKeys.updatedAt,
    sortKey: 'updated_at',
    cellBuilder: (_, row) => AppDateText(value: row.updatedAt),
  ),
];

Widget _amount(CostEntry row, String? value) => costAmount(
  value,
  currencyId: row.currencyId,
  decimalPlaces: row.currencyDecimalPlaces,
  increment: row.currencyRoundingIncrement,
  method: row.currencyRoundingMethod,
  code: row.currencyCode,
);
