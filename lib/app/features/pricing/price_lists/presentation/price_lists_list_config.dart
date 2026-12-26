import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_effect.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_lists_data_section.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_launcher.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

CrudListConfig<
  PriceList,
  PriceListQuery,
  PriceListListCubit,
  PriceListMutatedEffect
>
get priceListsListConfig => CrudListConfig(
  screenId: 'pricing.priceLists',
  titleKey: PricingKeys.titleLists,
  manageAccess: Permissions.pricing.manage,
  capabilities: const CrudCapabilities(bulkSelection: false),
  searchHintKey: PricingKeys.searchLists,
  addLabelKey: PricingKeys.addList,
  createCubit: () => sl<PriceListListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig<PriceListQuery, PriceListListCubit>(
    options: const [
      FilterBarSortOption(key: 'name', label: PricingKeys.sortName),
      FilterBarSortOption(key: 'code', label: PricingKeys.sortCode),
      FilterBarSortOption(key: 'price_type', label: PricingKeys.sortType),
      FilterBarSortOption(key: 'updated_at', label: PricingKeys.sortUpdated),
    ],
    current: (q) => [FilterBarSort(q.sort, q.ascending)],
    tableKey: (q) => q.sort,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) {
      if (sorts.isNotEmpty)
        cubit.setSort(sorts.first.key, sorts.first.ascending);
    },
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<PriceListStatusFilter>(
      requestKey: (
        slot.cubit,
        q.copyWith(status: PriceListStatusFilter.all, page: 1, pageSize: 1),
      ),
      selected: q.status,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: PricingKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: PriceListStatusFilter.active,
        ),
        StatItem(
          labelKey: PricingKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: PriceListStatusFilter.inactive,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(q),
      onSelected: (status) => slot.cubit.setStatus(
        q.status == status ? PriceListStatusFilter.all : status,
      ),
    );
  },
  filterControls: (slot) => [
    AppSwitch(
      value: slot.state.query.showMerged,
      labelKey: PricingKeys.showMerged,
      onChanged: slot.cubit.setShowMerged,
    ),
    CoreEntityPickerField<PriceListTypeFilter>(
      label: PricingKeys.type.tr(context: slot.context),
      hint: PricingKeys.allTypes.tr(context: slot.context),
      options: [
        AppEntityOption(
          value: PriceListTypeFilter.retail,
          label: PricingKeys.retail.tr(context: slot.context),
        ),
        AppEntityOption(
          value: PriceListTypeFilter.wholesale,
          label: PricingKeys.wholesale.tr(context: slot.context),
        ),
        AppEntityOption(
          value: PriceListTypeFilter.special,
          label: PricingKeys.special.tr(context: slot.context),
        ),
      ],
      selected: slot.state.query.type == PriceListTypeFilter.all
          ? const []
          : [slot.state.query.type],
      onChanged: (values) =>
          slot.cubit.setType(values.firstOrNull ?? PriceListTypeFilter.all),
    ),
    CoreEntityPickerField<PriceListStatusFilter>(
      label: PricingKeys.status.tr(context: slot.context),
      hint: PricingKeys.allStatuses.tr(context: slot.context),
      options: [
        AppEntityOption(
          value: PriceListStatusFilter.active,
          label: PricingKeys.active.tr(context: slot.context),
        ),
        AppEntityOption(
          value: PriceListStatusFilter.inactive,
          label: PricingKeys.inactive.tr(context: slot.context),
        ),
      ],
      selected: slot.state.query.status == PriceListStatusFilter.all
          ? const []
          : [slot.state.query.status],
      onChanged: (values) =>
          slot.cubit.setStatus(values.firstOrNull ?? PriceListStatusFilter.all),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: PricingKeys.searchLists,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.type != PriceListTypeFilter.all)
      FilterBarFilter(
        id: 'type',
        label: PricingKeys.type,
        value: _typeLabel(slot.state.query.type).tr(context: slot.context),
        onRemove: () => slot.cubit.setType(PriceListTypeFilter.all),
      ),
    if (slot.state.query.showMerged)
      FilterBarFilter(
        id: 'merged',
        label: PricingKeys.showMerged,
        value: PricingKeys.merged.tr(context: slot.context),
        onRemove: () => slot.cubit.setShowMerged(false),
      ),
    if (slot.state.query.status != PriceListStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: PricingKeys.status,
        value:
            (slot.state.query.status == PriceListStatusFilter.active
                    ? PricingKeys.active
                    : PricingKeys.inactive)
                .tr(context: slot.context),
        onRemove: () => slot.cubit.setStatus(PriceListStatusFilter.all),
      ),
  ],
  // A single crumb would only repeat the page title.
  breadcrumb: (context) => const AppBreadcrumb(items: []),
  flows: CrudFlowsConfig<PriceList, PriceListListCubit>(
    showEditor: (context, {item, duplicate = false}) async {
      if (item?.mergedIntoId != null && !duplicate) return false;
      return await showPriceListEditor(
            context,
            item: item,
            duplicate: duplicate,
          ) !=
          null;
    },
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (row) => row.name,
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
    isActive: (row) => row.isActive,
    canEdit: (row) => row.mergedIntoId == null,
    labels: const CrudLabels(
      edit: PricingKeys.edit,
      duplicate: PricingKeys.duplicateList,
      activate: PricingKeys.activate,
      deactivate: PricingKeys.deactivate,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle,
      deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
  ),
  dataSection: buildPriceListsDataSection,
);

AppKey _typeLabel(PriceListTypeFilter value) => switch (value) {
  PriceListTypeFilter.all => PricingKeys.allTypes,
  PriceListTypeFilter.retail => PricingKeys.retail,
  PriceListTypeFilter.wholesale => PricingKeys.wholesale,
  PriceListTypeFilter.special => PricingKeys.special,
};
